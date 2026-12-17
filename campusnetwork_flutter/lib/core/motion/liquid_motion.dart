import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// Telegram-Grade Liquid Physics Engine (Impeller 60-120fps)
/// - Uses real SpringDescription / SpringSimulation rather than linear timers
/// - Automatically honors MediaQuery.disableAnimations (reduced-motion accessibility)
class LiquidSprings {
  /// Snappy tactile tap bounce (visibly responsive squish & pop)
  static const snappy = SpringDescription(mass: 1.0, stiffness: 420, damping: 20);

  /// Bouncy FAB & ShareFan radial pop
  static const bouncy = SpringDescription(mass: 1.0, stiffness: 320, damping: 18);

  /// Smooth Telegram-like sheet / card wheel glide
  static const smooth = SpringDescription(mass: 1.0, stiffness: 260, damping: 24);

  static bool reducedMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;
}

/// Reusable tactile spring-scale press wrapper with visible press feedback & haptic click.
/// Wraps buttons, cards, pills, and icons so every touch feels unmistakably alive.
class LiquidTap extends StatefulWidget {
  const LiquidTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scaleDown = 0.95,
    this.haptic = true,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scaleDown;
  final bool haptic;
  final bool enabled;

  @override
  State<LiquidTap> createState() => _LiquidTapState();
}

class _LiquidTapState extends State<LiquidTap> with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _glowCtrl;
  bool _pressed = false;
  Offset _tapPos = Offset.zero;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController.unbounded(vsync: this, value: 1.0);
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 240),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  void _animateTo(double target, {bool pressed = false, Offset? localPos}) {
    if (_pressed != pressed && mounted) {
      setState(() {
        _pressed = pressed;
        if (localPos != null) _tapPos = localPos;
      });
    }
    if (LiquidSprings.reducedMotion(context)) {
      _ctrl.value = target;
      return;
    }
    if (pressed) {
      _glowCtrl.forward(from: 0);
      _ctrl.animateTo(
        target,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
      );
    } else {
      _glowCtrl.reverse();
      final sim = SpringSimulation(LiquidSprings.snappy, _ctrl.value, target, 0);
      _ctrl.animateWith(sim);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = LiquidSprings.reducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled
          ? (d) => _animateTo(widget.scaleDown, pressed: true, localPos: d.localPosition)
          : null,
      onTapUp: widget.enabled
          ? (_) {
              _animateTo(1.0, pressed: false);
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            }
          : null,
      onTapCancel: widget.enabled ? () => _animateTo(1.0, pressed: false) : null,
      onLongPress: widget.enabled && widget.onLongPress != null
          ? () {
              _animateTo(1.0, pressed: false);
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress?.call();
            }
          : null,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Transform.scale(
          scale: _ctrl.value,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 90),
            opacity: _pressed ? 0.88 : 1.0,
            child: child,
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (!reduced)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _glowCtrl,
                    builder: (_, __) {
                      if (_glowCtrl.value <= 0.01) return const SizedBox.shrink();
                      return CustomPaint(
                        painter: _TapSpecularPainter(center: _tapPos, progress: _glowCtrl.value),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TapSpecularPainter extends CustomPainter {
  _TapSpecularPainter({required this.center, required this.progress});
  final Offset center;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.longestSide * 0.55).clamp(24.0, 120.0) * (0.4 + 0.6 * progress);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.22 * progress),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.shortestSide * 0.4)));
    canvas.drawCircle(center, r, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TapSpecularPainter old) =>
      old.center != center || old.progress != progress;
}
