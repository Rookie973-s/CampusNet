import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Shared Avatar Size Tokens (§2 — matches React AVATAR_SIZES).
enum CnAvatarSize {
  xs(24),
  sm(32),
  md(40),
  lg(56),
  xl(84);

  const CnAvatarSize(this.px);
  final double px;
}

/// Bundled soft-3D student avatar scene assets (optimised WebP, shared with Web).
class CnSceneAvatars {
  CnSceneAvatars._();
  static const wave = 'assets/images/avatars/avatar-student-wave.webp';
  static const glasses = 'assets/images/avatars/avatar-student-glasses.webp';
  static const female = 'assets/images/avatars/avatar-student-female.webp';
  static const books = 'assets/images/avatars/avatar-student-books.webp';
  static const sug = 'assets/images/avatars/avatar-sug-official.webp';
  static const communityGroup = 'assets/images/avatars/avatar-community-group.webp';
}

Color parseHexColor(String? hex, {Color fallback = const Color(0xFF3B82F6)}) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceFirst('#', '');
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

String _extractInitials(String? initials, String? name) {
  final raw = (initials != null && initials.trim().isNotEmpty && initials.trim() != '?')
      ? initials.trim()
      : (name ?? '').trim();
  if (raw.isEmpty) return '';
  final parts = raw.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return raw.substring(0, raw.length >= 2 ? 2 : 1).toUpperCase();
}

/// Unified Avatar component (§2):
/// - Sizes xs–xl (or explicit `radius`/`dimension`)
/// - Optional accent ring
/// - Clean initials fallback & cached network image
class CnAvatar extends StatelessWidget {
  const CnAvatar({
    super.key,
    this.imageUrl,
    this.assetPath,
    this.name,
    this.initials,
    this.backgroundColor,
    this.bgHex,
    this.size = CnAvatarSize.md,
    this.customSize,
    this.ring = false,
    this.ringColor,
    this.online = false,
    this.borderColor,
  });

  final String? imageUrl;
  final String? assetPath;
  final String? name;
  final String? initials;
  final Color? backgroundColor;
  final String? bgHex;
  final CnAvatarSize size;
  final double? customSize;
  final bool ring;
  final Color? ringColor;
  final bool online;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final dim = customSize ?? size.px;
    final theme = Theme.of(context);
    final bg = backgroundColor ?? parseHexColor(bgHex, fallback: theme.colorScheme.primary);
    final surface = borderColor ?? theme.scaffoldBackgroundColor;
    final label = _extractInitials(initials, name);

    Widget inner;
    if (assetPath != null && assetPath!.isNotEmpty) {
      inner = Image.asset(
        assetPath!,
        width: dim,
        height: dim,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(dim, label),
      );
    } else if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      inner = CachedNetworkImage(
        imageUrl: imageUrl!.trim(),
        width: dim,
        height: dim,
        fit: BoxFit.cover,
        placeholder: (_, __) => _fallback(dim, label),
        errorWidget: (_, __, ___) => _fallback(dim, label),
      );
    } else {
      inner = _fallback(dim, label);
    }

    Widget circle = Container(
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: surface, width: 2),
        boxShadow: ring
            ? [
                BoxShadow(
                  color: ringColor ?? theme.colorScheme.primary,
                  spreadRadius: 2.2,
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );

    if (!online) return circle;

    final dot = (dim * 0.25).clamp(9.0, 14.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              shape: BoxShape.circle,
              border: Border.all(color: surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fallback(double dim, String label) {
    if (label.isNotEmpty) {
      return Center(
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: (dim * 0.36).clamp(10.0, 28.0),
            letterSpacing: -0.3,
          ),
        ),
      );
    }
    return Icon(Icons.person_rounded, color: Colors.white.withValues(alpha: 0.92), size: dim * 0.56);
  }
}

/// Overlapping avatar cluster for member counts (Channel Head §10) & scenes.
class CnAvatarStack extends StatelessWidget {
  const CnAvatarStack({
    super.key,
    required this.avatars,
    this.size = CnAvatarSize.xs,
    this.overlap = 8,
    this.maxCount = 4,
  });

  final List<CnAvatar> avatars;
  final CnAvatarSize size;
  final double overlap;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final shown = avatars.take(maxCount).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final dim = size.px;
    final step = dim - overlap;
    final totalW = dim + (shown.length - 1) * step;
    return SizedBox(
      width: totalW,
      height: dim,
      child: Stack(
        children: [
          for (int i = 0; i < shown.length; i++)
            Positioned(
              left: i * step,
              child: shown[i],
            ),
        ],
      ),
    );
  }
}

/// Soft-3D character avatar disc for Sign-In, Onboarding, SUG, Library & Communities scenes.
class CnIllustratedAvatar extends StatelessWidget {
  const CnIllustratedAvatar({
    super.key,
    required this.assetPath,
    this.size = 92,
    this.discColor = const Color(0xFFFCE7F3),
    this.ring = false,
  });

  final String assetPath;
  final double size;
  final Color discColor;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: discColor,
        border: ring ? Border.all(color: Colors.white.withValues(alpha: 0.28), width: 3) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.face_retouching_natural_rounded,
          size: size * 0.52,
          color: Colors.black45,
        ),
      ),
    );
  }
}
