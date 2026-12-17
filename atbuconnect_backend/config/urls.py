"""
Root URL configuration for the CampusNetwork (Cenet) backend.

All API routes are namespaced under /api/. Each app owns its own
urls.py which is included here.
"""

from django.conf import settings
from django.contrib import admin
from django.http import Http404, HttpResponse, StreamingHttpResponse
from django.urls import include, path, re_path
from django.views.static import serve

from config import seo as seo_views
from departments.admin_tenancy import switch_admin_campus_view


def _parse_range_header(header: str, total_size: int):
    if not header or not header.startswith("bytes=") or total_size <= 0:
        return None
    spec = header[6:].split(",", 1)[0].strip()
    if "-" not in spec:
        return None
    start_s, end_s = spec.split("-", 1)
    try:
        if start_s == "":
            length = int(end_s)
            start = max(0, total_size - length)
            end = total_size - 1
        else:
            start = int(start_s)
            end = int(end_s) if end_s else total_size - 1
    except ValueError:
        return None
    if start < 0 or start >= total_size or end < start:
        return None
    return start, min(end, total_size - 1)


def _iter_stored_media_range(blob, start: int, end: int):
    if not blob.is_chunked:
        raw = bytes(blob.data)
        yield raw[start:end + 1]
        return
    from media_app.models import StoredMediaChunk
    from media_app.storage import CHUNK_SIZE

    first_idx = start // CHUNK_SIZE
    last_idx = end // CHUNK_SIZE
    qs = StoredMediaChunk.objects.filter(
        media=blob, index__gte=first_idx, index__lte=last_idx
    ).order_by("index")
    for ch in qs.iterator(chunk_size=4):
        chunk_start = ch.index * CHUNK_SIZE
        raw = bytes(ch.data)
        slice_start = max(0, start - chunk_start)
        slice_end = min(len(raw), (end - chunk_start) + 1)
        if slice_start < slice_end:
            yield raw[slice_start:slice_end]


def cached_media_serve(request, path, document_root=None, show_indexes=False):
    """Serve public media from PostgreSQL (`StoredMediaFile` + `StoredMediaChunk`) with disk fallback.

    Supports HTTP 206 Partial Content Range streaming so iOS Safari, Android Chrome & Flutter
    video players scrub and play uploaded MP4/MOV clips smoothly without loading full videos in RAM.
    """
    clean = str(path or "").replace("\\", "/").lstrip("/")
    if clean:
        from media_app.models import StoredMediaFile
        blob = StoredMediaFile.objects.filter(name=clean, is_private=False).defer("data").first()
        if blob is not None:
            if not blob.is_chunked:
                blob = StoredMediaFile.objects.filter(pk=blob.pk).first()
            total = blob.size if blob.is_chunked else len(bytes(blob.data))
            ctype = blob.content_type or "application/octet-stream"
            byte_range = _parse_range_header(request.META.get("HTTP_RANGE", ""), total)
            if byte_range is not None:
                start, end = byte_range
                length = (end - start) + 1
                resp = StreamingHttpResponse(
                    _iter_stored_media_range(blob, start, end),
                    status=206,
                    content_type=ctype,
                )
                resp["Content-Range"] = f"bytes {start}-{end}/{total}"
                resp["Content-Length"] = str(length)
            elif blob.is_chunked:
                resp = StreamingHttpResponse(
                    _iter_stored_media_range(blob, 0, max(0, total - 1)),
                    status=200,
                    content_type=ctype,
                )
                resp["Content-Length"] = str(total)
            else:
                raw = bytes(blob.data)
                resp = HttpResponse(raw, content_type=ctype)
                resp["Content-Length"] = str(len(raw))
            resp["Accept-Ranges"] = "bytes"
            resp["Cache-Control"] = "public, max-age=31536000, immutable"
            resp["X-Content-Type-Options"] = "nosniff"
            return resp
    # Fallback to local disk for any pre-existing legacy media files
    try:
        response = serve(request, path, document_root=document_root, show_indexes=show_indexes)
    except Http404:
        raise
    if response.status_code == 200:
        response.setdefault("Cache-Control", "public, max-age=31536000, immutable")
    return response


api_urlpatterns = [
    # Auth, users, profiles, verification, SUG directory
    path("", include("accounts.urls")),
    # Departments / faculties
    path("", include("departments.urls")),
    # Questions, comments/answers, votes, likes, bookmarks, mentions
    path("", include("questions.urls")),
    # SUG applications (ApplyPage.jsx)
    path("", include("staffapp.urls")),
    # Media posts
    path("", include("media_app.urls")),
    # Notifications
    path("", include("notifications.urls")),
    # Academic PDF library
    path("library/", include("library.urls")),
    # Communities (Module 1)
    path("", include("communities.urls")),
    # SUG Chat system (Module 4)
    path("", include("chat.urls")),
    # Advertising & Ad Tracking (Module 3)
    path("", include("advertising.urls")),
    # Live SEO Sitemap & Quora/Reddit-style SSR pages for search engine crawlers
    path("seo/sitemap.xml", seo_views.sitemap_xml_view, name="seo-sitemap"),
    path("seo/home/", seo_views.seo_home_or_feed_view, {"mode": "home"}, name="seo-home"),
    path("seo/feed/", seo_views.seo_home_or_feed_view, {"mode": "feed"}, name="seo-feed"),
    path("seo/q/<str:lookup>/", seo_views.seo_question_view, name="seo-question"),
    path("seo/community/<slug:slug>/", seo_views.seo_community_view, name="seo-community"),
    path("seo/campus/<str:code>/", seo_views.seo_campus_view, name="seo-campus"),
]

urlpatterns = [
    path("admin/switch-campus/<str:code>/", switch_admin_campus_view, name="switch-admin-campus"),
    path("admin/", admin.site.urls),
    # Versioned API (/api/v1/...) + backward-compatible unversioned alias (/api/...)
    path("api/v1/", include(api_urlpatterns)),
    path("api/", include(api_urlpatterns)),
]

if not getattr(settings, "USE_S3_MEDIA", False):
    # Serve public media from PostgreSQL StoredMediaFile (with disk fallback) in both dev & production
    urlpatterns += [
        re_path(r"^media/(?P<path>.*)$", cached_media_serve, {"document_root": settings.MEDIA_ROOT}),
    ]
