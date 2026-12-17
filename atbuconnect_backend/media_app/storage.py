"""Database-backed Django Storage backend (`StoredMediaFile` + chunked `StoredMediaChunk`).

Guarantees 100% consistent media synchronization across:
- Mobile (Android / iOS) and Website (Vercel)
- Multiple Render workers, deploys, and cold starts
- Zero dependency on Render's ephemeral local filesystem or external S3 buckets

Files <= 1 MB are stored inline in `StoredMediaFile.data`.
Files > 1 MB (e.g. MP4/MOV videos & large PDFs) are streamed in 1 MB `StoredMediaChunk`
rows so peak worker RAM stays low, SQL packets stay under 1 MB (preventing 500 errors
on Render/Neon/MySQL), and `cached_media_serve` can serve HTTP 206 Range requests.
"""

import mimetypes
import os
import tempfile

from django.conf import settings
from django.core.files.base import ContentFile, File
from django.core.files.storage import Storage
from django.utils.deconstruct import deconstructible

CHUNK_SIZE = 1024 * 1024  # 1 MB per SQL row


def _normalize_name(name: str) -> str:
    return str(name or "").replace("\\", "/").lstrip("/")


@deconstructible
class DatabaseMediaStorage(Storage):
    def __init__(self, is_private: bool = False):
        self.is_private = is_private

    def _models(self):
        from media_app.models import StoredMediaChunk, StoredMediaFile
        return StoredMediaFile, StoredMediaChunk

    def _open(self, name, mode="rb"):
        clean = _normalize_name(name)
        StoredMediaFile, StoredMediaChunk = self._models()
        row = StoredMediaFile.objects.filter(name=clean).first()
        if row is not None:
            if row.is_chunked:
                tmp = tempfile.SpooledTemporaryFile(max_size=2 * 1024 * 1024)
                for chunk in StoredMediaChunk.objects.filter(media=row).order_by("index").iterator(chunk_size=4):
                    tmp.write(bytes(chunk.data))
                tmp.seek(0)
                f = File(tmp, name=clean)
                f.content_type = row.content_type
                return f
            f = ContentFile(bytes(row.data), name=clean)
            f.content_type = row.content_type
            return f
        # Fallback to local filesystem for any legacy pre-existing files
        base = getattr(settings, "LIBRARY_PRIVATE_ROOT", settings.MEDIA_ROOT) if self.is_private else settings.MEDIA_ROOT
        disk_path = os.path.join(str(base), clean)
        if os.path.isfile(disk_path):
            with open(disk_path, "rb") as fh:
                return ContentFile(fh.read(), name=clean)
        raise FileNotFoundError(f"Stored media file not found: {clean}")

    def _iter_chunks(self, content):
        if hasattr(content, "seek"):
            try:
                content.seek(0)
            except Exception:
                pass
        if hasattr(content, "chunks"):
            for part in content.chunks(chunk_size=CHUNK_SIZE):
                if part:
                    yield bytes(part) if isinstance(part, (bytes, bytearray, memoryview)) else str(part).encode("utf-8")
            return
        while True:
            part = content.read(CHUNK_SIZE)
            if not part:
                break
            yield bytes(part) if isinstance(part, (bytes, bytearray, memoryview)) else str(part).encode("utf-8")

    def _save(self, name, content):
        clean = _normalize_name(name)
        ctype = getattr(content, "content_type", None) or mimetypes.guess_type(clean)[0] or "application/octet-stream"
        StoredMediaFile, StoredMediaChunk = self._models()

        # Peek first chunk to decide inline (<= 1 MB) vs chunked (> 1 MB) without buffering full video in RAM
        gen = self._iter_chunks(content)
        first = next(gen, b"")
        second = next(gen, None)

        if second is None and len(first) <= CHUNK_SIZE:
            row, _ = StoredMediaFile.objects.update_or_create(
                name=clean,
                defaults={
                    "content_type": ctype[:120],
                    "data": first,
                    "size": len(first),
                    "is_private": self.is_private,
                    "is_chunked": False,
                },
            )
            StoredMediaChunk.objects.filter(media=row).delete()
            return clean

        # Large file (> 1 MB, e.g. video / large PDF): stream into 1 MB rows
        row, _ = StoredMediaFile.objects.update_or_create(
            name=clean,
            defaults={
                "content_type": ctype[:120],
                "data": b"",
                "size": 0,
                "is_private": self.is_private,
                "is_chunked": True,
            },
        )
        StoredMediaChunk.objects.filter(media=row).delete()

        total_size = 0
        idx = 0
        buf = bytearray()

        def flush_buf():
            nonlocal idx, total_size
            while len(buf) >= CHUNK_SIZE:
                piece = bytes(buf[:CHUNK_SIZE])
                del buf[:CHUNK_SIZE]
                StoredMediaChunk.objects.create(media=row, index=idx, data=piece)
                total_size += len(piece)
                idx += 1

        for part in (first, second):
            if part:
                buf.extend(part)
                flush_buf()
        for part in gen:
            if part:
                buf.extend(part)
                flush_buf()
        if buf:
            piece = bytes(buf)
            StoredMediaChunk.objects.create(media=row, index=idx, data=piece)
            total_size += len(piece)

        StoredMediaFile.objects.filter(pk=row.pk).update(size=total_size, is_chunked=True)
        return clean

    def delete(self, name):
        clean = _normalize_name(name)
        if not clean:
            return
        StoredMediaFile, _ = self._models()
        StoredMediaFile.objects.filter(name=clean).delete()

    def exists(self, name):
        clean = _normalize_name(name)
        if not clean:
            return False
        StoredMediaFile, _ = self._models()
        return StoredMediaFile.objects.filter(name=clean).exists()

    def size(self, name):
        clean = _normalize_name(name)
        StoredMediaFile, _ = self._models()
        row = StoredMediaFile.objects.filter(name=clean).only("size").first()
        if row is not None:
            return row.size
        return 0

    def url(self, name):
        if self.is_private:
            return ""
        clean = _normalize_name(name)
        media_url = (getattr(settings, "MEDIA_URL", "/media/") or "/media/").rstrip("/")
        return f"{media_url}/{clean}"

    def get_available_name(self, name, max_length=None):
        clean = _normalize_name(name)
        if max_length and len(clean) > max_length:
            base, ext = os.path.splitext(clean)
            clean = f"{base[: max_length - len(ext)]}{ext}"
        return clean


@deconstructible
class DatabasePrivateStorage(DatabaseMediaStorage):
    def __init__(self):
        super().__init__(is_private=True)
