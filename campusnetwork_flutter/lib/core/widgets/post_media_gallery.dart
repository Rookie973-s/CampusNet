import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../motion/liquid_motion.dart';
import '../theme/app_theme.dart';

/// Shared multi-image collage & video attachment viewer for Feed cards & Discussion screens.
/// - Displays 1, 2, 3, 4, or 5-6 images in an X-style responsive collage grid
/// - Tapping any image opens a full-screen swipeable, pinch-to-zoom lightbox
/// - Displays video attachments with play trigger & duration badge
class PostMediaGallery extends StatelessWidget {
  const PostMediaGallery({
    super.key,
    required this.media,
    this.compact = false,
  });

  final List<QuestionMediaItem> media;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final images = media.where((m) => m.kind == 'image' && m.url.isNotEmpty).toList();
    final videos = media.where((m) => m.kind == 'video' && m.url.isNotEmpty).toList();
    if (images.isEmpty && videos.isEmpty) return const SizedBox.shrink();

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty) _ImageCollage(images: images, compact: compact),
          if (videos.isNotEmpty) ...[
            if (images.isNotEmpty) const SizedBox(height: 8),
            for (final v in videos) _VideoAttachmentCard(item: v),
          ],
        ],
      ),
    );
  }
}

class _ImageCollage extends StatelessWidget {
  const _ImageCollage({required this.images, required this.compact});

  final List<QuestionMediaItem> images;
  final bool compact;

  void _openLightbox(BuildContext context, int initialIndex) {
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close photo viewer',
      barrierColor: Colors.black.withValues(alpha: 0.94),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _PhotoLightbox(
        urls: images.map((e) => e.url).toList(),
        initialIndex: initialIndex,
      ),
    );
  }

  Widget _tile(BuildContext context, int index, {int extraCount = 0}) {
    final c = context.cn;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openLightbox(context, index),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: images[index].url,
            fit: BoxFit.cover,
            placeholder: (_, __) => ColoredBox(color: c.surfaceMuted),
            errorWidget: (_, __, ___) => ColoredBox(
              color: c.surfaceMuted,
              child: Icon(Icons.broken_image_outlined, color: c.textSecondary, size: 26),
            ),
          ),
          if (extraCount > 0)
            ColoredBox(
              color: Colors.black.withValues(alpha: 0.56),
              child: Center(
                child: Text(
                  '+$extraCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = images.length;
    const gap = 3.0;

    Widget grid;
    if (count == 1) {
      grid = SizedBox(
        width: double.infinity,
        height: compact ? 225 : 265,
        child: _tile(context, 0),
      );
    } else if (count == 2) {
      grid = SizedBox(
        width: double.infinity,
        height: compact ? 205 : 230,
        child: Row(
          children: [
            Expanded(child: _tile(context, 0)),
            const SizedBox(width: gap),
            Expanded(child: _tile(context, 1)),
          ],
        ),
      );
    } else if (count == 3) {
      grid = SizedBox(
        width: double.infinity,
        height: compact ? 230 : 260,
        child: Row(
          children: [
            Expanded(flex: 11, child: _tile(context, 0)),
            const SizedBox(width: gap),
            Expanded(
              flex: 10,
              child: Column(
                children: [
                  Expanded(child: _tile(context, 1)),
                  const SizedBox(height: gap),
                  Expanded(child: _tile(context, 2)),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final extra = count > 4 ? count - 4 : 0;
      grid = SizedBox(
        width: double.infinity,
        height: compact ? 248 : 284,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _tile(context, 0)),
                  const SizedBox(width: gap),
                  Expanded(child: _tile(context, 1)),
                ],
              ),
            ),
            const SizedBox(height: gap),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _tile(context, 2)),
                  const SizedBox(width: gap),
                  Expanded(child: _tile(context, 3, extraCount: extra)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: grid,
    );
  }
}

class _VideoAttachmentCard extends StatelessWidget {
  const _VideoAttachmentCard({required this.item});
  final QuestionMediaItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    return LiquidTap(
      onTap: () {
        final uri = Uri.tryParse(item.url);
        if (uri != null) {
          launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          height: 200,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: c.accent.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: c.accent.withValues(alpha: 0.42),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tap to play video',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ],
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.videocam_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 5),
                      Text('Video', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoLightbox extends StatefulWidget {
  const _PhotoLightbox({required this.urls, required this.initialIndex});
  final List<String> urls;
  final int initialIndex;

  @override
  State<_PhotoLightbox> createState() => _PhotoLightboxState();
}

class _PhotoLightboxState extends State<_PhotoLightbox> {
  late final PageController _ctrl;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _ctrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _ctrl,
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: widget.urls[i],
                    fit: BoxFit.contain,
                    placeholder: (_, __) => const CircularProgressIndicator(color: Colors.white),
                    errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 42),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (widget.urls.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${_index + 1} / ${widget.urls.length}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  GestureDetector(
                    onTap: () => Navigator.of(context, rootNavigator: true).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
