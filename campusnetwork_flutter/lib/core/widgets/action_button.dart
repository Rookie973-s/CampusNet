import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../motion/motion.dart';

enum CnActionStatus { idle, loading, success, error }

/// Shared Fluid ActionButton (§3 & §13 — mirrors BEHAVIOR reference video & Web ActionButton):
/// - Compresses on press (scale 0.95 / 80ms)
/// - Morphs into a fluid luminous shimmer loading state (disabled in flight)
/// - Resolves to a crisp checkmark success state, or shakes ±6px on error
/// - >= 44px touch target, WCAG AA contrast, reduced-motion safe
class CnActionButton extends StatefulWidget {
  const CnActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loadingLabel = 'Processing…',
    this.successLabel = 'Done',
    this.status,
    this.loading = false,
    this.icon,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
    this.gradient,
    this.height = 50,
    this.borderRadius = 999,
    this.expand = true,
  });

  final String label;
  final Future<bool?> Function()? onPressed;
  final String loadingLabel;
  final String successLabel;
  final CnActionStatus? status;
  final bool loading;
  final IconData? icon;
  final Color? backgroundColor;
  final Color foregroundColor;
  final Gradient? gradient;
  final double height;
  final double borderRadius;
  final bool expand;

  @override
  State<CnActionButton> createState() => _CnActionButtonState();
}

class _CnActionButtonState extends State<CnActionButton> with SingleTickerProviderStateMixin {
  late final AnimationController _sheenCtrl;
  CnActionStatus _internal = CnActionStatus.idle;
  int _shakeCount = 0;
  bool _down = false;

  CnActionStatus get _status {
    if (widget.status != null) return widget.status!;
    if (widget.loading) return CnActionStatus.loading;
    return _internal;
  }

  @override
  void initState() {
    super.initState();
    _sheenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _syncSheen();
  }

  @override
  void didUpdateWidget(covariant CnActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == CnActionStatus.error && oldWidget.status != CnActionStatus.error) {
      _shakeCount++;
    }
    _syncSheen();
  }

  void _syncSheen() {
    if (_status == CnActionStatus.loading) {
      if (!_sheenCtrl.isAnimating) _sheenCtrl.repeat();
    } else {
      if (_sheenCtrl.isAnimating) _sheenCtrl.stop();
    }
  }

  @override
  void dispose() {
    _sheenCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (widget.onPressed == null || _status == CnActionStatus.loading) return;
    HapticFeedback.lightImpact();
    if (widget.status != null) {
      await widget.onPressed!();
      return;
    }
    setState(() => _internal = CnActionStatus.loading);
    _syncSheen();
    try {
      final res = await widget.onPressed!();
      if (!mounted) return;
      if (res == false) {
        setState(() {
          _internal = CnActionStatus.error;
          _shakeCount++;
        });
        _syncSheen();
        await Future.delayed(const Duration(milliseconds: 380));
        if (mounted) setState(() => _internal = CnActionStatus.idle);
      } else {
        HapticFeedback.mediumImpact();
        setState(() => _internal = CnActionStatus.success);
        _syncSheen();
        await Future.delayed(const Duration(milliseconds: 900));
        if (mounted) setState(() => _internal = CnActionStatus.idle);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _internal = CnActionStatus.error;
        _shakeCount++;
      });
      _syncSheen();
      await Future.delayed(const Duration(milliseconds: 380));
      if (mounted) setState(() => _internal = CnActionStatus.idle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = CnMotion.isReduced(context);
    final st = _status;
    final busy = st == CnActionStatus.loading;
    final success = st == CnActionStatus.success;
    final enabled = widget.onPressed != null && !busy;
    final theme = Theme.of(context);
    final bg = success
        ? const Color(0xFF059669)
        : (widget.backgroundColor ?? theme.colorScheme.primary);

    final isTransparent = widget.backgroundColor == Colors.transparent && !success;
    final btnBody = CnShake(
      trigger: _shakeCount,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                _handleTap();
              }
            : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        child: AnimatedScale(
          scale: (_down && !reduced)
              ? CnMotion.pressDownScale
              : (busy && !reduced ? 0.985 : 1.0),
          duration: reduced
              ? CnMotion.reduced
              : (_down ? CnMotion.pressDown : CnMotion.pressUp),
          curve: CnMotion.easeOut,
          child: AnimatedContainer(
            duration: CnMotion.duration(context, const Duration(milliseconds: 220)),
            curve: CnMotion.easeOut,
            height: widget.height.clamp(44.0, 64.0),
            width: widget.expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: isTransparent ? Colors.transparent : ((widget.gradient == null || success) ? bg : null),
              gradient: (!isTransparent && !success && widget.gradient != null) ? widget.gradient : null,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: isTransparent
                  ? const []
                  : [
                      BoxShadow(
                        color: bg.withValues(alpha: success ? 0.34 : 0.24),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (busy && !reduced)
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _sheenCtrl,
                      builder: (_, __) {
                        final slide = (_sheenCtrl.value * 2.6) - 1.3;
                        return FractionalTranslation(
                          translation: Offset(slide, 0),
                          child: Container(
                            width: 140,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(alpha: 0.3),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                AnimatedSwitcher(
                  duration: CnMotion.duration(context, const Duration(milliseconds: 220)),
                  switchInCurve: CnMotion.easeOut,
                  switchOutCurve: CnMotion.easeInOut,
                  child: busy
                      ? Row(
                          key: const ValueKey('loading'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.foregroundColor.withValues(alpha: 0.9),
                                boxShadow: [
                                  BoxShadow(
                                    color: widget.foregroundColor.withValues(alpha: 0.55),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              widget.loadingLabel,
                              style: TextStyle(
                                color: widget.foregroundColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        )
                      : success
                          ? Row(
                              key: const ValueKey('success'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_rounded, color: widget.foregroundColor, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  widget.successLabel,
                                  style: TextStyle(
                                    color: widget.foregroundColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              key: const ValueKey('idle'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.icon != null) ...[
                                  Icon(widget.icon, color: widget.foregroundColor, size: 18),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  widget.label,
                                  style: TextStyle(
                                    color: widget.foregroundColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: busy ? widget.loadingLabel : widget.label,
      child: btnBody,
    );
  }
}
