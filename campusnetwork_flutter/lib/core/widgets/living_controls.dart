import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../theme/app_theme.dart';
import 'soft_surface.dart';

/// Living Switch (Addendum v2 §C — DROPDOWN reference video):
/// Capsule thumb swells 1.0 -> 1.28 on press, stretches gently during toggle/drag,
/// and settles with a spring while the track fills smoothly with a soft tint.
class SoftSwitch extends StatefulWidget {
  const SoftSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  @override
  State<SoftSwitch> createState() => _SoftSwitchState();
}

class _SoftSwitchState extends State<SoftSwitch> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final reduced = CnMotion.isReduced(context);
    final active = widget.activeColor ?? c.success;
    final enabled = widget.onChanged != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              HapticFeedback.lightImpact();
              widget.onChanged?.call(!widget.value);
            }
          : null,
      onTapCancel: () => setState(() => _pressed = false),
      onHorizontalDragEnd: enabled
          ? (d) {
              setState(() => _pressed = false);
              final vx = d.primaryVelocity ?? 0;
              if (vx > 80 && !widget.value) widget.onChanged?.call(true);
              if (vx < -80 && widget.value) widget.onChanged?.call(false);
            }
          : null,
      child: Semantics(
        toggled: widget.value,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: AnimatedContainer(
            duration: reduced ? CnMotion.reduced : const Duration(milliseconds: 240),
            curve: CnMotion.easeOut,
            width: 56,
            height: 32,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: widget.value
                  ? active.withValues(alpha: 0.90)
                  : (context.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0xFFCBD5E1).withValues(alpha: 0.85)),
              boxShadow: [
                BoxShadow(
                  color: widget.value
                      ? active.withValues(alpha: 0.30)
                      : Colors.black.withValues(alpha: context.isDark ? 0.3 : 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: AnimatedAlign(
              duration: reduced ? CnMotion.reduced : const Duration(milliseconds: 260),
              curve: CnMotion.spring,
              alignment: widget.value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: reduced ? CnMotion.reduced : const Duration(milliseconds: 160),
                curve: CnMotion.easeOut,
                width: _pressed && !reduced ? 33 : 26,
                height: 26,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: _pressed ? 10 : 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Living Segmented Control (Addendum v2 §C):
/// Active soft pill stretches smoothly toward the next segment before settling.
class SoftSegmentedControl extends StatelessWidget {
  const SoftSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final reduced = CnMotion.isReduced(context);
    final idx = options.indexOf(selected).clamp(0, options.length - 1);

    return SoftSurface.lite(
      radius: 999,
      padding: const EdgeInsets.all(4),
      color: c.surfaceMuted,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final segW = constraints.maxWidth / options.length;
          return SizedBox(
            height: 38,
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: reduced ? CnMotion.reduced : const Duration(milliseconds: 280),
                  curve: CnMotion.spring,
                  left: idx * segW,
                  top: 0,
                  bottom: 0,
                  width: segW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: c.accent.withValues(alpha: 0.34),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (int i = 0; i < options.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (options[i] != selected) {
                              HapticFeedback.selectionClick();
                              onChanged(options[i]);
                            }
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: reduced ? CnMotion.reduced : CnMotion.fast,
                              style: TextStyle(
                                color: i == idx ? Colors.white : c.textSecondary,
                                fontSize: 12.2,
                                fontWeight: i == idx ? FontWeight.w800 : FontWeight.w700,
                              ),
                              child: Text(options[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Pressable wrapper with radial specular touch-point glow (Addendum v2 §C: 160ms in / 240ms out)
/// alongside scale spring feedback.
class SoftPressGlow extends StatefulWidget {
  const SoftPressGlow({
    super.key,
    required this.child,
    this.onTap,
    this.radius = 22,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;

  @override
  State<SoftPressGlow> createState() => _SoftPressGlowState();
}

class _SoftPressGlowState extends State<SoftPressGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _glowCtrl;
  Offset _tapLocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 240),
    );
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = CnMotion.isReduced(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (d) {
        if (reduced) return;
        _tapLocal = d.localPosition;
        _glowCtrl.forward(from: 0);
      },
      onTapUp: (_) {
        if (!reduced) _glowCtrl.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () {
        if (!reduced) _glowCtrl.reverse();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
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
                        painter: _SpecularBloomPainter(
                          center: _tapLocal,
                          progress: _glowCtrl.value,
                          isDark: context.isDark,
                        ),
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

class _SpecularBloomPainter extends CustomPainter {
  _SpecularBloomPainter({
    required this.center,
    required this.progress,
    required this.isDark,
  });

  final Offset center;
  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final maxR = (size.longestSide * 0.65).clamp(48.0, 180.0);
    final r = maxR * (0.35 + 0.65 * progress);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: (isDark ? 0.16 : 0.34) * progress),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularBloomPainter old) =>
      old.center != center || old.progress != progress || old.isDark != isDark;
}
