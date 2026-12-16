import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/university/university_provider.dart';
import '../../core/widgets/cn_avatar.dart';
import '../../core/widgets/morphism_widgets.dart';
import '../feed/feed_screen.dart';
import 'auth_provider.dart';

class _OnbStage {
  const _OnbStage({
    required this.key,
    required this.headline,
    required this.subtitle,
    required this.accent,
    required this.backdropLight,
    required this.backdropDark,
  });

  final String key;
  final String headline;
  final String subtitle;
  final Color accent;
  final Color backdropLight;
  final Color backdropDark;
}

const _stages = [
  _OnbStage(
    key: 'welcome',
    headline: 'Welcome to Campus Network',
    subtitle: 'Your campus, your community, your connection — all in one place.',
    accent: Color(0xFFF97316),
    backdropLight: Color(0xFFFDBA74),
    backdropDark: Color(0xFFFB923C),
  ),
  _OnbStage(
    key: 'feeds',
    headline: 'Live campus feeds & communities',
    subtitle: 'Ask questions, read real student answers and join communities built around what you love.',
    accent: Color(0xFF2563EB),
    backdropLight: Color(0xFF93C5FD),
    backdropDark: Color(0xFF3B82F6),
  ),
  _OnbStage(
    key: 'library',
    headline: 'Your library & your identity',
    subtitle: 'Download course PDFs, find verified SUG representatives and build your student profile.',
    accent: Color(0xFF16A34A),
    backdropLight: Color(0xFF86EFAC),
    backdropDark: Color(0xFF22C55E),
  ),
];

/// §5 3-Stage Onboarding ("Choose University" reference) + Lightly Restyled University Picker.
/// Preserves existing routing (/intro, /choose-university) and selection logic (ATBU, FUHSA, SAZU).
class GlobalWelcomeScreen extends ConsumerStatefulWidget {
  const GlobalWelcomeScreen({super.key, this.startAtPicker = false});

  final bool startAtPicker;

  @override
  ConsumerState<GlobalWelcomeScreen> createState() => _GlobalWelcomeScreenState();
}

class _GlobalWelcomeScreenState extends ConsumerState<GlobalWelcomeScreen> {
  late bool _showPicker;
  int _page = 0;
  final PageController _pageCtrl = PageController();

  @override
  void initState() {
    super.initState();
    _showPicker = widget.startAtPicker;
  }

  @override
  void didUpdateWidget(covariant GlobalWelcomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.startAtPicker != oldWidget.startAtPicker) {
      setState(() => _showPicker = widget.startAtPicker);
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _openPicker() {
    HapticFeedback.lightImpact();
    setState(() => _showPicker = true);
  }

  void _nextSlide() {
    HapticFeedback.selectionClick();
    if (_page < _stages.length - 1) {
      _pageCtrl.nextPage(
        duration: CnMotion.duration(context, const Duration(milliseconds: 300)),
        curve: CnMotion.easeOut,
      );
    } else {
      _openPicker();
    }
  }

  Future<void> _selectUniversity(UniversityConfig uni) async {
    HapticFeedback.mediumImpact();
    final auth = ref.read(authProvider);
    final isOg = auth.user?.isOgAdmin ?? false;
    if (auth.isAuthenticated && !isOg && auth.user!.university != uni.code) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Your account belongs to ${universityByCode(auth.user!.university).shortName}. Sign out to browse ${uni.shortName}.',
          ),
        ),
      );
      return;
    }

    await ref.read(universityProvider.notifier).select(uni.code, markChosen: true);
    ref.invalidate(departmentsProvider);
    ref.invalidate(feedProvider);
    if (!mounted) return;
    if (auth.isAuthenticated && isOg) {
      context.go('/feed');
    } else {
      context.go('/landing');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bg = isDark ? const Color(0xFF0A0D14) : Colors.white;
    final txt = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF526277);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Back arrow + step badge
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  if (_showPicker || _page > 0)
                    CnPressable(
                      onTap: () {
                        if (_showPicker) {
                          if (widget.startAtPicker && context.canPop()) {
                            context.pop();
                          } else {
                            setState(() => _showPicker = false);
                          }
                        } else {
                          _pageCtrl.previousPage(
                            duration: CnMotion.duration(context, const Duration(milliseconds: 260)),
                            curve: CnMotion.easeOut,
                          );
                        }
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.arrow_back_rounded, size: 20, color: txt),
                      ),
                    )
                  else
                    const SizedBox(width: 44, height: 44),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _showPicker ? 'Bauchi State · 3 Campuses' : '${_page + 1} / ${_stages.length}',
                      style: TextStyle(color: mut, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: AnimatedSwitcher(
                duration: CnMotion.duration(context, CnMotion.page),
                switchInCurve: CnMotion.easeOut,
                switchOutCurve: CnMotion.easeInOut,
                child: _showPicker
                    ? _buildUniversityPicker(context, isDark: isDark, txt: txt, mut: mut)
                    : _buildOnboardingStages(context, isDark: isDark, txt: txt, mut: mut),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingStages(
    BuildContext context, {
    required bool isDark,
    required Color txt,
    required Color mut,
  }) {
    final stage = _stages[_page];
    final isFinal = _page == _stages.length - 1;
    final progress = (_page + 1) / _stages.length;

    return Column(
      key: const ValueKey('onb-stages'),
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: _stages.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final s = _stages[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(26, 8, 26, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _StageAvatarHero(stage: s, isDark: isDark),
                    const SizedBox(height: 28),
                    Text(
                      s.headline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        height: 1.18,
                        letterSpacing: -0.5,
                        color: txt,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.55,
                        color: mut,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Page dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_stages.length, (i) {
            final active = i == _page;
            return GestureDetector(
              onTap: () => _pageCtrl.animateToPage(
                i,
                duration: CnMotion.duration(context, const Duration(milliseconds: 280)),
                curve: CnMotion.easeOut,
              ),
              child: AnimatedContainer(
                duration: CnMotion.duration(context, const Duration(milliseconds: 240)),
                curve: CnMotion.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 28 : 9,
                height: 9,
                decoration: BoxDecoration(
                  color: active ? stage.accent : mut.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 22),

        // Circular progress-ring arrow button -> Choose university pill on stage 3
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: AnimatedSwitcher(
            duration: CnMotion.duration(context, const Duration(milliseconds: 240)),
            child: isFinal
                ? CnPressable(
                    key: const ValueKey('choose-uni-pill'),
                    onTap: _nextSlide,
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.fromLTRB(26, 0, 14, 0),
                      decoration: BoxDecoration(
                        color: stage.accent,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: stage.accent.withValues(alpha: 0.34),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Choose university',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                          ),
                        ],
                      ),
                    ),
                  )
                : CnPressable(
                    key: const ValueKey('ring-arrow'),
                    onTap: _nextSlide,
                    child: _ProgressArrowButton(
                      progress: progress,
                      ringColor: stage.accent,
                      buttonColor: _page == 0 ? const Color(0xFF0F172A) : stage.accent,
                      trackColor: mut.withValues(alpha: 0.22),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildUniversityPicker(
    BuildContext context, {
    required bool isDark,
    required Color txt,
    required Color mut,
  }) {
    final activeCode = ref.watch(universityProvider).code;
    return ListView(
      key: const ValueKey('picker-body'),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      children: [
        const Center(child: BrandMark(size: 56)),
        const SizedBox(height: 10),
        Text(
          'Your Campus · Your Community · Your Connection',
          textAlign: TextAlign.center,
          style: TextStyle(color: mut, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        ),
        const SizedBox(height: 14),
        Text(
          'Choose Your University',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            height: 1.18,
            letterSpacing: -0.4,
            color: txt,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Select your campus to enter your dedicated university space, faculties, library, and community.',
          textAlign: TextAlign.center,
          style: TextStyle(color: mut, fontSize: 13.5, height: 1.5),
        ),
        const SizedBox(height: 22),
        for (final u in kUniversityList) ...[
          _UniversityCard(
            uni: u,
            selected: activeCode == u.code,
            isDark: isDark,
            onTap: () => _selectUniversity(u),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _StageAvatarHero extends StatelessWidget {
  const _StageAvatarHero({required this.stage, required this.isDark});
  final _OnbStage stage;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? const Color(0xFF161C28) : Colors.white;
    final txt = isDark ? Colors.white : const Color(0xFF0F172A);

    if (stage.key == 'welcome') {
      return SizedBox(
        height: 250,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: -0.24,
              child: Container(
                width: 226,
                height: 204,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [stage.backdropLight, stage.backdropDark]),
                  borderRadius: BorderRadius.circular(88),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: surface, width: 6),
              ),
              child: const CnIllustratedAvatar(
                assetPath: CnSceneAvatars.wave,
                size: 194,
                discColor: Color(0xFFFCE7F3),
              ),
            ),
            Positioned(
              top: 18,
              right: 16,
              child: _FloatChip(
                icon: Icons.school_rounded,
                iconColor: const Color(0xFFF97316),
                label: 'Bauchi Campuses',
                bg: surface,
                textColor: txt,
              ),
            ),
          ],
        ),
      );
    }

    if (stage.key == 'feeds') {
      return SizedBox(
        height: 250,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              bottom: 6,
              child: Container(
                width: 210,
                height: 170,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [stage.backdropLight, stage.backdropDark],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(110),
                    bottom: Radius.circular(28),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              left: 6,
              child: _FloatChip(label: '“Got MTH201 past Qs?”', bg: surface, textColor: txt),
            ),
            Positioned(
              top: 52,
              right: 6,
              child: _FloatChip(
                icon: Icons.check_circle_rounded,
                iconColor: const Color(0xFF2563EB),
                label: '“Uploaded to Library!”',
                bg: surface,
                textColor: txt,
              ),
            ),
            Positioned(
              bottom: 18,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Transform.translate(
                    offset: const Offset(16, -6),
                    child: const CnIllustratedAvatar(
                      assetPath: CnSceneAvatars.glasses,
                      size: 86,
                      discColor: Color(0xFFDBEAFE),
                      ring: true,
                    ),
                  ),
                  const CnIllustratedAvatar(
                    assetPath: CnSceneAvatars.female,
                    size: 114,
                    discColor: Color(0xFFD1FAE5),
                    ring: true,
                  ),
                  Transform.translate(
                    offset: const Offset(-16, -6),
                    child: const CnIllustratedAvatar(
                      assetPath: CnSceneAvatars.wave,
                      size: 86,
                      discColor: Color(0xFFFCE7F3),
                      ring: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: 0.22,
            child: Container(
              width: 226,
              height: 204,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [stage.backdropLight, stage.backdropDark]),
                borderRadius: BorderRadius.circular(88),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: surface, width: 6),
            ),
            child: const CnIllustratedAvatar(
              assetPath: CnSceneAvatars.books,
              size: 194,
              discColor: Color(0xFFFEF3C7),
            ),
          ),
          Positioned(
            top: 16,
            left: 10,
            child: _FloatChip(
              icon: Icons.description_rounded,
              iconColor: const Color(0xFF16A34A),
              label: 'Course PDFs',
              bg: surface,
              textColor: txt,
            ),
          ),
          Positioned(
            bottom: 16,
            right: 10,
            child: _FloatChip(
              icon: Icons.verified_rounded,
              iconColor: const Color(0xFF16A34A),
              label: 'Verified ID',
              bg: surface,
              textColor: txt,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatChip extends StatelessWidget {
  const _FloatChip({
    required this.label,
    required this.bg,
    required this.textColor,
    this.icon,
    this.iconColor,
  });
  final String label;
  final Color bg;
  final Color textColor;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: iconColor ?? textColor),
            const SizedBox(width: 5),
          ],
          Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _ProgressArrowButton extends StatelessWidget {
  const _ProgressArrowButton({
    required this.progress,
    required this.ringColor,
    required this.buttonColor,
    required this.trackColor,
  });

  final double progress;
  final Color ringColor;
  final Color buttonColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: CnMotion.duration(context, const Duration(milliseconds: 320)),
      curve: CnMotion.easeOut,
      builder: (_, val, child) => SizedBox(
        width: 74,
        height: 74,
        child: CustomPaint(
          painter: _RingPainter(progress: val, color: ringColor, trackColor: trackColor),
          child: Center(child: child),
        ),
      ),
      child: AnimatedContainer(
        duration: CnMotion.duration(context, const Duration(milliseconds: 240)),
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: buttonColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: buttonColor.withValues(alpha: 0.28), blurRadius: 14, offset: const Offset(0, 6)),
          ],
        ),
        child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 22),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.trackColor});
  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    final active = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color || old.trackColor != trackColor;
}

class _UniversityCard extends StatelessWidget {
  const _UniversityCard({
    required this.uni,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final UniversityConfig uni;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF151923) : const Color(0xFFF8FAFC);
    final border = selected
        ? uni.accent
        : (isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0));
    final txt = isDark ? Colors.white : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return CnPressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: CnMotion.duration(context, const Duration(milliseconds: 220)),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border, width: selected ? 2 : 1.2),
          boxShadow: [
            BoxShadow(
              color: selected ? uni.accent.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [uni.primaryDark, uni.primary],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(
                uni.shortName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    uni.name,
                    style: TextStyle(color: txt, fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.25),
                  ),
                  const SizedBox(height: 3),
                  Text(uni.location, style: TextStyle(color: mut, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: uni.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_forward_rounded, size: 18, color: uni.accent),
            ),
          ],
        ),
      ),
    );
  }
}
