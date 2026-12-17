import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tier 2 optional refractive glass flag (Addendum v2 §D).
/// Default false: Tier 1 custom-painter SoftSurface + MorphMenu ships on all devices at 60fps.
const bool kUseRefractiveGlass = false;

/// Centralised Soft-Rim Surface tokens (Addendum v2 §A).
/// Surfaces stay mostly solid and tinted (bodyOpacity 0.88-0.96), defined by a soft
/// directional gradient rim (top-left catchlight -> fading sides -> faint bottom-right echo).
@immutable
class SoftSurfaceTokens {
  const SoftSurfaceTokens({
    this.rimOpacity = 0.28,
    this.rimWidth = 1.25,
    this.bodyOpacity = 0.94,
    this.blur = 15.0,
    this.radius = 24.0,
  });

  final double rimOpacity;
  final double rimWidth;
  final double bodyOpacity;
  final double blur;
  final double radius;

  static SoftSurfaceTokens forTheme(BuildContext context, {double radius = 24.0, bool rich = false}) {
    final isDark = context.isDark;
    return SoftSurfaceTokens(
      rimOpacity: isDark ? (rich ? 0.30 : 0.22) : (rich ? 0.88 : 0.72),
      rimWidth: rich ? 1.35 : 1.0,
      bodyOpacity: rich ? (isDark ? 0.90 : 0.93) : (isDark ? 0.96 : 0.96),
      blur: rich ? 15.0 : 0.0,
      radius: radius,
    );
  }
}

/// Shared Soft-Rim Surface widget (Addendum v2 §A & Performance Patch §E).
///
/// Two performance-engineered variants:
/// - [SoftSurface.lite]: for scrolling list items (feed posts, notifications, communities,
///   library cards). Pre-built 1px gradient rim with NO MaskFilter.blur, NO BackdropFilter,
///   NO saveLayer, single subtle static shadow, flat vertical gradient fill, RepaintBoundary.
/// - [SoftSurface.rich]: for fixed high-impact surfaces (top bar, bottom nav, MorphMenu
///   panel, share sheet). Blurred gradient rim (MaskFilter.blur ~1.0), soft top inner
///   highlight + faint bottom inner shadow, tinted vertical gradient (0.88-0.96), optional
///   BackdropFilter blur (12-18) when scrolling content sits beneath it, RepaintBoundary.
class SoftSurface extends StatelessWidget {
  const SoftSurface.lite({
    super.key,
    required this.child,
    this.radius = 24.0,
    this.padding,
    this.margin,
    this.color,
    this.tint,
    this.rimOpacity,
    this.rimWidth = 1.0,
    this.bodyOpacity,
  })  : _isRich = false,
        blur = 0.0,
        useBackdropBlur = false;

  const SoftSurface.rich({
    super.key,
    required this.child,
    this.radius = 26.0,
    this.padding,
    this.margin,
    this.color,
    this.tint,
    this.rimOpacity,
    this.rimWidth = 1.35,
    this.bodyOpacity,
    this.blur = 15.0,
    this.useBackdropBlur = true,
  }) : _isRich = true;

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? tint;
  final double? rimOpacity;
  final double rimWidth;
  final double? bodyOpacity;
  final double blur;
  final bool useBackdropBlur;
  final bool _isRich;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final isDark = context.isDark;
    final tokens = SoftSurfaceTokens.forTheme(context, radius: radius, rich: _isRich);
    final effectiveRimOpacity = (rimOpacity ?? tokens.rimOpacity).clamp(0.0, 1.0);
    final effectiveBodyOpacity = (bodyOpacity ?? tokens.bodyOpacity).clamp(0.84, 1.0);
    final rawBase = color ?? (_isRich ? c.surfaceElevated : c.surface);
    final base = tint != null
        ? Color.alphaBlend(tint!.withValues(alpha: isDark ? 0.14 : 0.08), rawBase)
        : rawBase;

    final topFill = Color.lerp(base, Colors.white, isDark ? 0.055 : 0.45)!
        .withValues(alpha: effectiveBodyOpacity);
    final bottomFill = Color.lerp(base, isDark ? Colors.black : const Color(0xFFDCE5F2), isDark ? 0.14 : 0.18)!
        .withValues(alpha: effectiveBodyOpacity);

    final shape = radius >= 900
        ? const StadiumBorder()
        : ContinuousRectangleBorder(borderRadius: BorderRadius.circular(radius * 1.45));

    Widget surface = Container(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topFill, bottomFill],
        ),
        shadows: _isRich
            ? [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.48)
                      : const Color(0xFF0F172A).withValues(alpha: 0.11),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: const Offset(0, 12),
                ),
                if (isDark)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.035),
                    blurRadius: 10,
                    offset: const Offset(-2, -2),
                  ),
              ]
            : [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.34)
                      : const Color(0xFF0F172A).withValues(alpha: 0.07),
                  blurRadius: 14,
                  spreadRadius: -3,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: CustomPaint(
        foregroundPainter: _SoftRimPainter(
          radius: radius,
          rimWidth: rimWidth,
          rimOpacity: effectiveRimOpacity,
          isDark: isDark,
          isRich: _isRich,
        ),
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );

    if (_isRich && useBackdropBlur && blur > 0) {
      surface = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: surface,
        ),
      );
    }

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }

    return RepaintBoundary(child: surface);
  }
}

/// Cached Paint soft directional rim painter:
/// - Brightest at top-left, weaker echo at bottom-right, fading to 0 alpha on sides.
/// - Rich mode softens rim with MaskFilter.blur(BlurStyle.normal, 1.0) + faint top/bottom inner glow.
/// - Lite mode uses zero blur (100% GPU-cheap for long scrolling feeds).
class _SoftRimPainter extends CustomPainter {
  _SoftRimPainter({
    required this.radius,
    required this.rimWidth,
    required this.rimOpacity,
    required this.isDark,
    required this.isRich,
  });

  final double radius;
  final double rimWidth;
  final double rimOpacity;
  final bool isDark;
  final bool isRich;

  final Paint _rimPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _innerTopPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _innerBotPaint = Paint()..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final r = radius >= 900 ? size.shortestSide / 2 : radius.clamp(0.0, size.shortestSide / 2);
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(rimWidth * 0.5), Radius.circular(r));

    final hiAlpha = rimOpacity;
    final echoAlpha = (rimOpacity * 0.42).clamp(0.0, 1.0);
    final rimColor = isDark ? Colors.white : Colors.white;

    _rimPaint
      ..strokeWidth = rimWidth
      ..maskFilter = isRich ? const MaskFilter.blur(BlurStyle.normal, 1.0) : null
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          rimColor.withValues(alpha: hiAlpha),
          rimColor.withValues(alpha: 0.0),
          rimColor.withValues(alpha: 0.0),
          rimColor.withValues(alpha: echoAlpha),
        ],
        stops: const [0.0, 0.36, 0.70, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, _rimPaint);

    if (isRich) {
      // Subtle top inner highlight + faint bottom inner volume shadow
      final innerRect = rect.deflate(rimWidth + 0.6);
      final innerR = (r - rimWidth).clamp(0.0, innerRect.shortestSide / 2);
      final innerRRect = RRect.fromRectAndRadius(innerRect, Radius.circular(innerR));

      _innerTopPaint
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.11 : 0.55),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(innerRect);
      canvas.drawRRect(innerRRect, _innerTopPaint);

      _innerBotPaint
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.center,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: isDark ? 0.24 : 0.06),
          ],
        ).createShader(innerRect);
      canvas.drawRRect(innerRRect, _innerBotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SoftRimPainter old) =>
      old.radius != radius ||
      old.rimWidth != rimWidth ||
      old.rimOpacity != rimOpacity ||
      old.isDark != isDark ||
      old.isRich != isRich;
}
