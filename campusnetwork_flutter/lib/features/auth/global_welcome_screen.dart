import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/motion/liquid_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/university/university_provider.dart';
import '../../core/widgets/morphism_widgets.dart';
import '../feed/feed_screen.dart';
import 'auth_provider.dart';
import 'landing_screen.dart';

class _IntroSlide {
  const _IntroSlide({
    required this.title,
    required this.subtitle,
    required this.eyebrow,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final String eyebrow;
  final Color accent;
}

const _slides = [
  _IntroSlide(
    eyebrow: 'YOUR CAMPUS · YOUR COMMUNITY · YOUR CONNECTION',
    title: 'Welcome to\nCampusNetwork',
    subtitle: 'Where students come together to talk, share lecture PDFs, ask questions, and learn from each other in real time.',
    accent: Color(0xFF10B981),
  ),
  _IntroSlide(
    eyebrow: 'ACADEMIC LIBRARY · CAMPUS FEED · POLLS',
    title: 'Ask, Learn &\nGrow Together',
    subtitle: 'Access verified course PDFs, join campus communities, and get answers from peers and SUG representatives.',
    accent: Color(0xFF2563EB),
  ),
  _IntroSlide(
    eyebrow: 'THREE UNIVERSITIES · ONE SHARED PLATFORM',
    title: 'Your University,\nYour Own Space',
    subtitle: 'Dedicated campus branding, faculties, feeds, and communities tailored separately for ATBU, FUHSA, and SAZU.',
    accent: Color(0xFF9F1239),
  ),
];

/// Global Welcome & University Selection Screen (Club-House Orbital Intro + 3-University Picker).
class GlobalWelcomeScreen extends ConsumerStatefulWidget {
  const GlobalWelcomeScreen({super.key, this.startAtPicker = false});

  final bool startAtPicker;

  @override
  ConsumerState<GlobalWelcomeScreen> createState() => _GlobalWelcomeScreenState();
}

class _GlobalWelcomeScreenState extends ConsumerState<GlobalWelcomeScreen>
    with SingleTickerProviderStateMixin {
  late bool _showPicker;
  int _page = 0;
  final PageController _pageCtrl = PageController();
  late final AnimationController _orbitCtrl;

  @override
  void initState() {
    super.initState();
    _showPicker = widget.startAtPicker;
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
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
    _orbitCtrl.dispose();
    super.dispose();
  }

  void _openPicker() {
    HapticFeedback.lightImpact();
    setState(() => _showPicker = true);
  }

  void _nextSlide() {
    HapticFeedback.selectionClick();
    if (_page < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    } else {
      _openPicker();
    }
  }

  Future<void> _selectUniversity(UniversityConfig uni) async {
    HapticFeedback.mediumImpact();
    final auth = ref.read(authProvider);
    if (auth.isAuthenticated && auth.user!.university != uni.code) {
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
    // Reset feed cache so guest switching campuses immediately sees the new university's feed
    ref.invalidate(feedProvider);
    if (!mounted) return;
    context.go('/landing');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bg = isDark ? const Color(0xFF0A0F1A) : const Color(0xFFF7FAFC);
    final txt = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 340),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showPicker
              ? _buildUniversityPicker(context, isDark: isDark, txt: txt, mut: mut)
              : _buildOrbitalIntro(context, isDark: isDark, txt: txt, mut: mut),
        ),
      ),
    );
  }

  Widget _buildOrbitalIntro(
    BuildContext context, {
    required bool isDark,
    required Color txt,
    required Color mut,
  }) {
    final slide = _slides[_page];
    return Column(
      key: const ValueKey('intro-stage'),
      children: [
        // Top Bar: Back + Skip
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              if (_page > 0)
                LiquidTap(
                  onTap: () => _pageCtrl.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                  ),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_back_rounded, size: 20, color: txt),
                  ),
                )
              else
                const SizedBox(width: 40, height: 40),
              const Spacer(),
              LiquidTap(
                onTap: _openPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(
                    'Skip',
                    style: TextStyle(color: mut, fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Orbital Rings Hero (Club House inspired)
        Expanded(
          flex: 5,
          child: Center(
            child: AnimatedBuilder(
              animation: _orbitCtrl,
              builder: (_, __) => _OrbitalHero(
                progress: _orbitCtrl.value,
                accent: slide.accent,
                isDark: isDark,
              ),
            ),
          ),
        ),

        // Carousel Copy
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            s.eyebrow,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: s.accent,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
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

              // Expanding Pill Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? slide.accent : mut.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 22),

              // Primary Pill CTA
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: LiquidTap(
                  onTap: _nextSlide,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: slide.accent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: slide.accent.withValues(alpha: 0.36),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _page == _slides.length - 1 ? 'Get Started' : 'Next',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Already have an account? Sign In
              LiquidTap(
                onTap: () => showAuthSheet(context, initialRegister: false),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(color: mut, fontSize: 13.5),
                      children: [
                        const TextSpan(text: 'Already have an account? '),
                        TextSpan(
                          text: 'Sign In',
                          style: TextStyle(color: txt, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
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
    return Column(
      key: const ValueKey('picker-stage'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              LiquidTap(
                onTap: () {
                  if (widget.startAtPicker && context.canPop()) {
                    context.pop();
                  } else {
                    setState(() => _showPicker = false);
                  }
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.arrow_back_rounded, size: 20, color: txt),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Bauchi State · 3 Campuses',
                  style: TextStyle(color: mut, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            children: [
              const Center(child: BrandMark(size: 62)),
              const SizedBox(height: 14),
              Text(
                'Choose Your University\nto Get Started',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  height: 1.16,
                  letterSpacing: -0.4,
                  color: txt,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your feeds, faculties, PDF library, communities, and theme will tailor exclusively to your campus.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mut, fontSize: 13.8, height: 1.5),
              ),
              const SizedBox(height: 22),

              for (final u in kUniversityList) ...[
                _UniversityCard(
                  uni: u,
                  isDark: isDark,
                  selected: activeCode == u.code && ref.watch(universityProvider).chosen,
                  onTap: () => _selectUniversity(u),
                ),
                const SizedBox(height: 14),
              ],

              const SizedBox(height: 8),
              Center(
                child: LiquidTap(
                  onTap: () => showAuthSheet(context, initialRegister: false),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(color: mut, fontSize: 13.5),
                        children: [
                          const TextSpan(text: 'Already registered? '),
                          TextSpan(
                            text: 'Sign In directly',
                            style: TextStyle(color: txt, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UniversityCard extends StatelessWidget {
  const _UniversityCard({
    required this.uni,
    required this.isDark,
    required this.selected,
    required this.onTap,
  });

  final UniversityConfig uni;
  final bool isDark;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? const Color(0xFF141B29) : Colors.white;
    final txt = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return LiquidTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? uni.accent : (isDark ? Colors.white.withValues(alpha: 0.09) : const Color(0xFFE2E8F0)),
            width: selected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (selected ? uni.accent : Colors.black).withValues(alpha: isDark ? 0.25 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: uni.gradientColors,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: uni.accent.withValues(alpha: 0.34),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                uni.shortName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    uni.name,
                    style: TextStyle(
                      color: txt,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: uni.accent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          uni.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: mut, fontSize: 12.2, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: uni.accent.withValues(alpha: 0.14),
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

class _OrbitalHero extends StatelessWidget {
  const _OrbitalHero({
    required this.progress,
    required this.accent,
    required this.isDark,
  });

  final double progress;
  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    const double size = 276;
    const double cx = size / 2;
    const double cy = size / 2;
    final double angle = progress * 2 * math.pi;

    // 6 orbiting campus nodes (3 university badges + 3 feature icons)
    final nodes = [
      (radius: 112.0, offset: 0.0, bg: const Color(0xFF10B981), icon: Icons.forum_rounded, text: null),
      (radius: 112.0, offset: 2.1, bg: const Color(0xFF2563EB), icon: Icons.menu_book_rounded, text: null),
      (radius: 112.0, offset: 4.2, bg: const Color(0xFF9F1239), icon: Icons.groups_rounded, text: null),
      (radius: 78.0, offset: 1.05, bg: const Color(0xFF0A1730), icon: null, text: 'ATBU'),
      (radius: 78.0, offset: 3.15, bg: const Color(0xFF4A040E), icon: null, text: 'FUHSA'),
      (radius: 78.0, offset: 5.25, bg: const Color(0xFF064E3B), icon: null, text: 'SAZU'),
    ];

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: const Size(size, size),
            painter: _OrbitalRingsPainter(
              color: (isDark ? Colors.white : const Color(0xFF0F172A)).withValues(alpha: 0.10),
              accent: accent.withValues(alpha: 0.16),
            ),
          ),

          // Orbiting Campus Nodes
          for (final n in nodes)
            Positioned(
              left: cx + n.radius * math.cos(angle + n.offset) - (n.text != null ? 24 : 18),
              top: cy + n.radius * math.sin(angle + n.offset) - (n.text != null ? 24 : 18),
              child: Container(
                width: n.text != null ? 48 : 36,
                height: n.text != null ? 48 : 36,
                decoration: BoxDecoration(
                  color: n.bg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF0A0F1A) : Colors.white,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: n.bg.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: n.text != null
                    ? Text(
                        n.text!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      )
                    : Icon(n.icon, size: 17, color: Colors.white),
              ),
            ),

          // Center Transparent BrandMark with subtle ambient glow (NO white box!)
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: isDark ? 0.28 : 0.16),
                    accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: const BrandMark(size: 74),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitalRingsPainter extends CustomPainter {
  _OrbitalRingsPainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    final accentRing = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, 54, accentRing);
    canvas.drawCircle(center, 78, ringPaint);
    canvas.drawCircle(center, 112, ringPaint);
    canvas.drawCircle(center, 134, ringPaint..color = color.withValues(alpha: 0.05));
  }

  @override
  bool shouldRepaint(covariant _OrbitalRingsPainter old) => old.color != color || old.accent != accent;
}
