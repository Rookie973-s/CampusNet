import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralised CampusNetwork (CNET) Motion Tokens & Helpers (§3)
/// Mirrors `atbuConnect/src/motion.js` & `styles/motion.css`.
/// Animates transform & opacity only (SizeTransition for expand/collapse).
/// Honours `MediaQuery.disableAnimations` by switching to opacity-only <= 120ms.
class CnMotion {
  CnMotion._();

  static const double pressDownScale = 0.95;
  static const Duration pressDown = Duration(milliseconds: 80);
  static const Duration pressUp = Duration(milliseconds: 200);

  static const Duration page = Duration(milliseconds: 250);
  static const double pageSlidePx = 14.0;

  static const Duration modalIn = Duration(milliseconds: 250);
  static const Duration modalOut = Duration(milliseconds: 180);

  static const Duration shake = Duration(milliseconds: 300);
  static const double shakeAmplitude = 6.0;

  static const Duration reveal = Duration(milliseconds: 350);
  static const Duration stagger = Duration(milliseconds: 55);

  static const Duration reduced = Duration(milliseconds: 120);

  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeInOut = Cubic(0.65, 0.0, 0.35, 1.0);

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
