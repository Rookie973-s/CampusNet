import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../theme/app_theme.dart';
import 'soft_surface.dart';

class MorphMenuItem {
  const MorphMenuItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.subtitle,
    this.selected = false,
    this.destructive = false,
    this.dotColor,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final String? subtitle;
  final bool selected;
  final bool destructive;
  final Color? dotColor;
}

/// Reusable MorphMenu / MorphOverlay (Addendum v2 §B — DROPDOWN reference video).
///
/// - Container-transform from the trigger's exact [Rect] & radius to the menu [Rect]
///   using `SpringSimulation(mass: 1, stiffness: 320, damping: 24)` (slight overshoot).
/// - Blob phase during first ~35% of open (pill/squircle radius + gentle squash/stretch)
///   resolving smoothly into a [SoftSurface.rich] panel.
/// - Items fade + scale (0.85 -> 1.0, 30ms stagger) once panel reaches ~70% size;
///   on close items fade first, then the panel melts back into the trigger rect.
/// - Automatically opens above or below trigger toward available space.
/// - Tap-outside & vertical drag-to-dismiss physically follow the finger then spring.
/// - Respects `MediaQuery.disableAnimations` (opacity-only fade, no morph or stretch).
Future<void> showMorphMenu({
  required BuildContext context,
  required GlobalKey triggerKey,
  required List<MorphMenuItem> items,
  double menuWidth = 236,
  double triggerRadius = 24,
  double panelRadius = 24,
  String? header,
}) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  final box = triggerKey.currentContext?.findRenderObject() as RenderBox?;
  final media = MediaQuery.of(context);
  final screen = media.size;

  Rect triggerRect;
  if (box != null && box.hasSize) {
    final pos = box.localToGlobal(Offset.zero);
    triggerRect = pos & box.size;
  } else {
    triggerRect = Rect.fromCenter(
      center: Offset(screen.width / 2, screen.height / 2),
      width: 48,
      height: 48,
    );
  }

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _MorphMenuOverlay(
      triggerRect: triggerRect,
      triggerRadius: triggerRadius,
      panelRadius: panelRadius,
      menuWidth: menuWidth,
      header: header,
      items: items,
      onDismissed: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _MorphMenuOverlay extends StatefulWidget {
  const _MorphMenuOverlay({
    required this.triggerRect,
    required this.triggerRadius,
    required this.panelRadius,
    required this.menuWidth,
    required this.items,
    required this.onDismissed,
    this.header,
  });

  final Rect triggerRect;
  final double triggerRadius;
  final double panelRadius;
  final double menuWidth;
  final String? header;
  final List<MorphMenuItem> items;
  final VoidCallback onDismissed;

  @override
  State<_MorphMenuOverlay> createState() => _MorphMenuOverlayState();
}

class _MorphMenuOverlayState extends State<_MorphMenuOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  static const _spring = SpringDescription(mass: 1.0, stiffness: 320, damping: 24);
  bool _closing = false;
  double _dragDy = 0.0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController.unbounded(vsync: this, value: 0.0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  void _open() {
    if (!mounted) return;
    if (CnMotion.isReduced(context)) {
      _ctrl.animateTo(1.0, duration: CnMotion.reduced, curve: Curves.easeOut);
    } else {
      _ctrl.animateWith(SpringSimulation(_spring, 0.0, 1.0, 0.2));
    }
  }

  Future<void> _close({VoidCallback? after}) async {
    if (_closing) return;
    _closing = true;
    HapticFeedback.selectionClick();
    if (CnMotion.isReduced(context)) {
      await _ctrl.animateTo(0.0, duration: CnMotion.reduced, curve: Curves.easeIn);
    } else {
      await _ctrl.animateTo(0.0, duration: const Duration(milliseconds: 210), curve: CnMotion.easeInOut);
    }
    widget.onDismissed();
    after?.call();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final reduced = CnMotion.isReduced(context);
    final mq = MediaQuery.of(context);
    final screen = mq.size;
    final topSafe = mq.padding.top + 12;
    final botSafe = mq.padding.bottom + 14;

    final itemHeight = 46.0;
    final headerH = widget.header != null ? 34.0 : 0.0;
    final desiredH = (widget.items.length * itemHeight + headerH + 16).clamp(84.0, screen.height * 0.56);
    final w = widget.menuWidth.clamp(180.0, screen.width - 24);

    final spaceBelow = screen.height - botSafe - widget.triggerRect.bottom;
    final spaceAbove = widget.triggerRect.top - topSafe;
    final openUp = spaceBelow < desiredH && spaceAbove > spaceBelow;

    final left = (widget.triggerRect.right - w)
        .clamp(12.0, (screen.width - w - 12.0).clamp(12.0, double.infinity));
    final top = openUp
        ? (widget.triggerRect.top - desiredH - 8).clamp(topSafe, screen.height - desiredH - botSafe)
        : (widget.triggerRect.bottom + 8).clamp(topSafe, screen.height - desiredH - botSafe);
    final targetRect = Rect.fromLTWH(left, top, w, desiredH);

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final rawT = _ctrl.value;
          final t = rawT.clamp(0.0, 1.15);
          final clamped = rawT.clamp(0.0, 1.0);

          final rect = reduced
              ? targetRect
              : Rect.lerp(widget.triggerRect, targetRect, t)!;

          // Blob phase during first ~35% of open (pill radius + subtle squash/stretch)
          double blobRadius;
          double sx = 1.0;
          double sy = 1.0;
          if (reduced) {
            blobRadius = widget.panelRadius;
          } else if (clamped < 0.35) {
            final p = clamped / 0.35;
            blobRadius = lerpDouble(widget.triggerRadius, widget.panelRadius + 10, p)!;
            sx = 1.0 - 0.05 * (1.0 - (2 * p - 1).abs());
            sy = 1.0 + 0.05 * (1.0 - (2 * p - 1).abs());
          } else {
            final p = (clamped - 0.35) / 0.65;
            blobRadius = lerpDouble(widget.panelRadius + 10, widget.panelRadius, p)!;
          }

          // Items appear after ~68% open; fade first on close
          final contentProgress = _closing
              ? ((clamped - 0.45) / 0.55).clamp(0.0, 1.0)
              : ((clamped - 0.62) / 0.38).clamp(0.0, 1.0);

          return Stack(
            children: [
              // Tap-outside scrim
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _close(),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: (context.isDark ? 0.36 : 0.16) * clamped),
                  ),
                ),
              ),
              Positioned(
                left: rect.left,
                top: rect.top + _dragDy,
                width: rect.width.clamp(36.0, screen.width - 16),
                height: rect.height.clamp(36.0, screen.height * 0.75),
                child: GestureDetector(
                  onVerticalDragUpdate: (d) {
                    setState(() => _dragDy = (_dragDy + d.delta.dy * 0.7).clamp(-80.0, 80.0));
                  },
                  onVerticalDragEnd: (d) {
                    if (_dragDy.abs() > 38 || (d.primaryVelocity ?? 0).abs() > 420) {
                      _close();
                    } else {
                      setState(() => _dragDy = 0);
                    }
                  },
                  child: Opacity(
                    opacity: clamped.clamp(0.0, 1.0),
                    child: Transform(
                      alignment: openUp ? Alignment.bottomRight : Alignment.topRight,
                      transform: Matrix4.diagonal3Values(sx, sy, 1.0),
                      child: SoftSurface.rich(
                        radius: blobRadius,
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        child: Opacity(
                          opacity: contentProgress,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.header != null)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                                    child: Text(
                                      widget.header!,
                                      style: TextStyle(
                                        color: c.textSecondary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                for (int i = 0; i < widget.items.length; i++)
                                  _MorphMenuRow(
                                    item: widget.items[i],
                                    progress: ((contentProgress * 1.4) - i * 0.08).clamp(0.0, 1.0),
                                    reduced: reduced,
                                    onSelect: () => _close(after: widget.items[i].onTap),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MorphMenuRow extends StatelessWidget {
  const _MorphMenuRow({
    required this.item,
    required this.progress,
    required this.reduced,
    required this.onSelect,
  });

  final MorphMenuItem item;
  final double progress;
  final bool reduced;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final fg = item.destructive
        ? c.danger
        : (item.selected ? c.accent : c.textPrimary);
    final scale = reduced ? 1.0 : lerpDouble(0.85, 1.0, progress)!;

    return Opacity(
      opacity: progress,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onSelect,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: item.selected ? c.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  if (item.dotColor != null) ...[
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(color: item.dotColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                  ] else if (item.icon != null) ...[
                    Icon(item.icon, size: 18, color: item.iconColor ?? fg),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fg,
                            fontSize: 13.5,
                            fontWeight: item.selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        if (item.subtitle != null && item.subtitle!.isNotEmpty)
                          Text(
                            item.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: c.textSecondary, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  if (item.selected) Icon(Icons.check_rounded, size: 17, color: c.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
