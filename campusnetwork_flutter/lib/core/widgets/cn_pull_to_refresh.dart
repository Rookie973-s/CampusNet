import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/motion.dart';
import '../theme/app_theme.dart';

/// Custom elastic-arch Pull-to-Refresh inspired by the Antigravity pull gesture,
/// featuring the CampusNetwork brand logo rising smoothly from a stretched
/// elastic curve and pulsing gently while reloading.
class CnPullToRefresh extends StatefulWidget {
  const CnPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.topOffset = 0.0,
    this.triggerDistance = 82.0,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double topOffset;
  final double triggerDistance;

  @override
  State<CnPullToRefresh> createState() => _CnPullToRefreshState();
}

class _CnPullToRefreshState extends State<CnPullToRefresh> with TickerProviderStateMixin {
  double _pull = 0.0;
  bool _refreshing = false;
  bool _armed = false;
  bool _dragging = false;

  late final AnimationController _settleCtrl;
  double _settleStart = 0.0;
  double _settleTarget = 0.0;

  late final AnimationController _pulseCtrl;

  static const double _maxPull = 128.0;
  static const double _holdHeight = 76.0;

  @override
  void initState() {
    super.initState();
    _settleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 280))
      ..addListener(() {
        final t = Curves.easeOutCubic.transform(_settleCtrl.value);
        setState(() {
          _pull = _settleStart + (_settleTarget - _settleStart) * t;
        });
      });

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
  }

  @override
  void dispose() {
    _settleCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _animatePullTo(double target, {Duration duration = const Duration(milliseconds: 280)}) {
    _settleCtrl.stop();
    _settleStart = _pull;
    _settleTarget = target;
    _settleCtrl.duration = duration;
    _settleCtrl.forward(from: 0.0);
  }

  Future<void> _triggerRefresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _armed = false;
    });
    _animatePullTo(_holdHeight, duration: const Duration(milliseconds: 220));
    _pulseCtrl.repeat(reverse: true);
    try {
      await Future.wait([
        widget.onRefresh(),
        Future<void>.delayed(const Duration(milliseconds: 520)),
      ]);
    } finally {
      if (mounted) {
        _pulseCtrl.stop();
        _pulseCtrl.value = 0.0;
        setState(() => _refreshing = false);
        _animatePullTo(0.0, duration: const Duration(milliseconds: 280));
      }
    }
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n.metrics.axis != Axis.vertical) return false;

    if (n is ScrollStartNotification) {
      if (n.dragDetails != null) {
        _dragging = true;
        if (!_refreshing) _settleCtrl.stop();
      }
    } else if (n is OverscrollNotification) {
      if (!_refreshing &&
          _dragging &&
          n.metrics.extentBefore <= 0.5 &&
          n.metrics.pixels <= n.metrics.minScrollExtent + 0.5 &&
          n.overscroll < 0) {
        final resistance = 1.0 - (_pull / _maxPull).clamp(0.0, 0.82);
        final next = (_pull + (-n.overscroll * 0.58 * resistance)).clamp(0.0, _maxPull);
        final nowArmed = next >= widget.triggerDistance;
        if (nowArmed && !_armed) {
          HapticFeedback.mediumImpact();
        }
        setState(() {
          _pull = next;
          _armed = nowArmed;
        });
      }
    } else if (n is ScrollUpdateNotification) {
      if (!_refreshing && _dragging) {
        if (n.metrics.pixels < n.metrics.minScrollExtent) {
          // iOS BouncingScrollPhysics pull-down
          final raw = (n.metrics.minScrollExtent - n.metrics.pixels).clamp(0.0, _maxPull * 1.4);
          final next = (_maxPull * (1 - math.exp(-raw / 95.0))).clamp(0.0, _maxPull);
          final nowArmed = next >= widget.triggerDistance;
          if (nowArmed && !_armed) {
            HapticFeedback.mediumImpact();
          }
          setState(() {
            _pull = next;
            _armed = nowArmed;
          });
        } else if (_pull > 0 && (n.scrollDelta ?? 0) > 0) {
          final next = (_pull - (n.scrollDelta ?? 0)).clamp(0.0, _maxPull);
          setState(() {
            _pull = next;
            _armed = next >= widget.triggerDistance;
          });
        }
      }
    } else if (n is ScrollEndNotification) {
      if (_dragging) {
        _dragging = false;
        if (!_refreshing && _pull > 0) {
          if (_armed || _pull >= widget.triggerDistance) {
            _triggerRefresh();
          } else {
            setState(() => _armed = false);
            _animatePullTo(0.0);
          }
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final isDark = context.isDark;
    final reduced = CnMotion.isReduced(context);
    final progress = (_pull / widget.triggerDistance).clamp(0.0, 1.35);
    final showHeader = _pull > 1.5 || _refreshing;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(0, reduced ? 0.0 : _pull * 0.65),
            child: widget.child,
          ),
          if (showHeader)
            Positioned(
              top: widget.topOffset,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: SizedBox(
                  height: (_pull + 24).clamp(24.0, _maxPull + 24),
                  child: AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, __) {
                      final pulse = _refreshing ? Curves.easeInOutSine.transform(_pulseCtrl.value) : 0.0;
                      final logoScale = _refreshing
                          ? (reduced ? 1.0 : 0.94 + 0.12 * pulse)
                          : (0.45 + 0.60 * progress.clamp(0.0, 1.0));
                      final logoOpacity = _refreshing ? 1.0 : (progress * 1.45).clamp(0.0, 1.0);
                      final archDepth = (_pull * 0.88).clamp(0.0, 108.0);
                      final floatY = _refreshing && !reduced ? -4.0 * math.sin(pulse * math.pi) : 0.0;

                      return Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          // Elastic Antigravity-style curved hairline arch
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _ElasticArchPainter(
                                depth: archDepth,
                                accent: c.accent,
                                lineColor: isDark
                                    ? Colors.white.withValues(alpha: _armed || _refreshing ? 0.36 : 0.20)
                                    : c.accent.withValues(alpha: _armed || _refreshing ? 0.42 : 0.22),
                                glowStrength: _refreshing ? (0.28 + 0.25 * pulse) : (_armed ? 0.30 : 0.12 * progress.clamp(0.0, 1.0)),
                                isDark: isDark,
                              ),
                            ),
                          ),
                          // Centered CampusNetwork Logo rising inside the arch
                          Positioned(
                            top: (archDepth * 0.28 + floatY).clamp(4.0, 60.0),
                            child: Opacity(
                              opacity: logoOpacity,
                              child: Transform.scale(
                                scale: logoScale,
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      if (_armed || _refreshing)
                                        BoxShadow(
                                          color: c.accent.withValues(alpha: _refreshing ? (0.28 + 0.28 * pulse) : 0.30),
                                          blurRadius: _refreshing ? (16 + 10 * pulse) : 14,
                                          spreadRadius: _refreshing ? (1 + 2 * pulse) : 1,
                                        ),
                                    ],
                                  ),
                                  child: Image.asset(
                                    'assets/images/cenet-logo.png',
                                    width: 42,
                                    height: 42,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ElasticArchPainter extends CustomPainter {
  const _ElasticArchPainter({
    required this.depth,
    required this.accent,
    required this.lineColor,
    required this.glowStrength,
    required this.isDark,
  });

  final double depth;
  final Color accent;
  final Color lineColor;
  final double glowStrength;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (depth <= 1.0 || size.width <= 0) return;

    final w = size.width;
    final midX = w * 0.5;
    final baseY = depth + 8.0;
    final peakY = 4.0;
    // Narrow smooth bell arch rising cleanly around the centered logo (matches Antigravity pull curve!)
    final shoulder = (w * 0.26).clamp(70.0, 130.0);

    final path = Path()
      ..moveTo(0, baseY)
      ..lineTo(midX - shoulder, baseY)
      ..cubicTo(
        midX - shoulder * 0.42,
        baseY,
        midX - shoulder * 0.28,
        peakY,
        midX,
        peakY,
      )
      ..cubicTo(
        midX + shoulder * 0.28,
        peakY,
        midX + shoulder * 0.42,
        baseY,
        midX + shoulder,
        baseY,
      )
      ..lineTo(w, baseY);

    // Subtle glowing radial aura tucked inside the arch peak
    if (glowStrength > 0.02) {
      final fillPath = Path.from(path)
        ..lineTo(w, baseY + 2)
        ..lineTo(0, baseY + 2)
        ..close();
      final fillPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment(0, -0.35),
          radius: 0.42,
          colors: [
            accent.withValues(alpha: glowStrength * (isDark ? 0.38 : 0.22)),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, baseY + 12));
      canvas.drawPath(fillPath, fillPaint);
    }

    // Crisp hairline elastic curve fading gently at far left & far right edges
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          lineColor.withValues(alpha: 0.0),
          lineColor.withValues(alpha: 0.65),
          lineColor,
          lineColor.withValues(alpha: 0.65),
          lineColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.20, 0.50, 0.80, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, baseY + 4));

    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ElasticArchPainter old) =>
      old.depth != depth ||
      old.glowStrength != glowStrength ||
      old.lineColor != lineColor ||
      old.isDark != isDark;
}
