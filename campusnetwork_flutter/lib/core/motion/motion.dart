import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralised CampusNetwork (CNET) Motion Tokens & Helpers (§3)
/// Mirrors `atbuConnect/src/motion.js` & `styles/motion.css`.
/// Animates transform & opacity only (SizeTransition for expand/collapse).
/// Honours `MediaQuery.disableAnimations` by switching to opacity-only <= 120ms.
class CnMotion {
  CnMotion._();

  // Core duration scale
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 500);

  static const double pressDownScale = 0.95;
  static const Duration pressDown = Duration(milliseconds: 80);
  static const Duration pressUp = Duration(milliseconds: 200);

  static const Duration page = Duration(milliseconds: 250);
  static const double pageSlidePx = 14.0;

  static const Duration modalIn = Duration(milliseconds: 250);
  static const Duration modalOut = Duration(milliseconds: 180);

  static const Duration shake = Duration(milliseconds: 300);
  static const double shakeAmplitude = 6.0;

  static const Duration reveal = Duration(milliseconds: 500);
  static const double revealSlidePx = 24.0;
  static const Duration stagger = Duration(milliseconds: 80);

  static const Duration reduced = Duration(milliseconds: 120);

  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeIn = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Curve easeInOut = Cubic(0.65, 0.0, 0.35, 1.0);
  static const Curve spring = Cubic(0.34, 1.56, 0.64, 1.0);

  static bool isReduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  static Duration duration(BuildContext context, Duration normal) =>
      isReduced(context) ? reduced : normal;
}

/// Tactile press feedback wrapper matching §3 tokens (scale 0.95 in 80ms, back to 1.0 in 200ms).
class CnPressable extends StatefulWidget {
  const CnPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.haptic = true,
    this.scaleDown = CnMotion.pressDownScale,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool haptic;
  final double scaleDown;

  @override
  State<CnPressable> createState() => _CnPressableState();
}

class _CnPressableState extends State<CnPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduced = CnMotion.isReduced(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled && widget.onTap != null
          ? (_) => setState(() => _down = true)
          : null,
      onTapUp: widget.enabled && widget.onTap != null
          ? (_) {
              setState(() => _down = false);
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap?.call();
            }
          : null,
      onTapCancel: widget.enabled ? () => setState(() => _down = false) : null,
      onLongPress: widget.enabled && widget.onLongPress != null
          ? () {
              setState(() => _down = false);
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress?.call();
            }
          : null,
      child: AnimatedScale(
        scale: (_down && !reduced) ? widget.scaleDown : 1.0,
        duration: reduced
            ? CnMotion.reduced
            : (_down ? CnMotion.pressDown : CnMotion.pressUp),
        curve: CnMotion.easeOut,
        child: AnimatedOpacity(
          opacity: _down ? 0.88 : 1.0,
          duration: reduced ? CnMotion.reduced : CnMotion.pressDown,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Validation shake wrapper (§3: 300ms, ±6px horizontal oscillation).
/// Increment [trigger] whenever a validation error occurs.
class CnShake extends StatefulWidget {
  const CnShake({
    super.key,
    required this.trigger,
    required this.child,
  });

  final int trigger;
  final Widget child;

  @override
  State<CnShake> createState() => _CnShakeState();
}

class _CnShakeState extends State<CnShake> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: CnMotion.shake);
  }

  @override
  void didUpdateWidget(covariant CnShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      if (!CnMotion.isReduced(context)) {
        _ctrl.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = _ctrl.value;
        final decay = 1.0 - t;
        final dx = math.sin(t * math.pi * 4) * CnMotion.shakeAmplitude * decay;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Smooth expand/collapse using SizeTransition + FadeTransition (§3 accepted exception).
class CnExpand extends StatelessWidget {
  const CnExpand({
    super.key,
    required this.expanded,
    required this.child,
  });

  final bool expanded;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dur = CnMotion.duration(context, const Duration(milliseconds: 220));
    return AnimatedSwitcher(
      duration: dur,
      switchInCurve: CnMotion.easeOut,
      switchOutCurve: CnMotion.easeInOut,
      transitionBuilder: (c, anim) {
        if (CnMotion.isReduced(context)) {
          return FadeTransition(opacity: anim, child: c);
        }
        return FadeTransition(
          opacity: anim,
          child: SizeTransition(sizeFactor: anim, alignment: Alignment.topCenter, child: c),
        );
      },
      child: expanded ? KeyedSubtree(key: const ValueKey('open'), child: child) : const SizedBox.shrink(key: ValueKey('closed')),
    );
  }
}

/// Chat message pop-in entrance (scale 0.8 -> 1.0, opacity 0 -> 1, 220ms slight overshoot).
class CnMessagePopIn extends StatefulWidget {
  const CnMessagePopIn({
    super.key,
    required this.child,
    this.alignment = Alignment.bottomCenter,
  });

  final Widget child;
  final Alignment alignment;

  @override
  State<CnMessagePopIn> createState() => _CnMessagePopInState();
}

class _CnMessagePopInState extends State<CnMessagePopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: CnMotion.base);
    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: CnMotion.spring),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: CnMotion.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (CnMotion.isReduced(context)) return widget.child;
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        alignment: widget.alignment,
        child: widget.child,
      ),
    );
  }
}

/// Spring pop feedback for like / bookmark icons when toggled on.
class CnLikePop extends StatelessWidget {
  const CnLikePop({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (CnMotion.isReduced(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(active),
      tween: Tween(begin: active ? 0.78 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: CnMotion.spring,
      builder: (_, scale, c) => Transform.scale(scale: scale, child: c),
      child: child,
    );
  }
}
