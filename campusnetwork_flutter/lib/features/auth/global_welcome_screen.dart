import 'dart:async';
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

const _bgCarouselSlides = [
  'assets/images/bg.webp',
  'assets/images/bgg.webp',
  'assets/images/bggg.webp',
  'assets/images/bgggg.webp',
];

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
    accent: Color(0xFF235347),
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
    accent: Color(0xFF6B5560),
  ),
];

/// Global Welcome & University Selection Screen:
/// - Cross-fading campus background image carousel (matching LandingScreen)
/// - Stage 1: Animated orbital intro carousel (no Skip, no Sign In shortcut)
/// - Stage 2: Choose Your University (ATBU, FUHSA, SAZU) -> dedicated welcome screen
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
  int _bgIdx = 0;
  Timer? _bgTimer;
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
    _bgTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _bgIdx = (_bgIdx + 1) % _bgCarouselSlides.length);
    });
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
    _bgTimer?.cancel();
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
    ref.invalidate(feedProvider);
    if (!mounted) return;
    context.go('/landing');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final cardBg = isDark
        ? const Color(0xEB111317)
        : const Color(0xF2FFFFFF);
    final txt = isDark ? const Color(0xFFF5F5F7) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF526277);

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFF0A1730),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Cross-fading campus photo background carousel (just like LandingScreen)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            child: Image.asset(
              _bgCarouselSlides[_bgIdx],
              key: ValueKey(_bgIdx),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          // Soft depth scrim over carousel photos
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0x88081020),
                  const Color(0xB8081020),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.92),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.65 : 0.28),
                      blurRadius: 34,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _showPicker
                      ? _buildUniversityPicker(context, isDark: isDark, txt: txt, mut: mut)
                      : _buildOrbitalIntro(context, isDark: isDark, txt: txt, mut: mut),
                ),
              ),
            ),
          ),
        ],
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
        // Top Bar: Back arrow + step counter (NO Skip button)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_page + 1} / ${_slides.length}',
                  style: TextStyle(color: mut, fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
            ],
          ),
        ),

        // Orbital Rings Hero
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
                      padding: const EdgeInsets.symmetric(horizontal: 24),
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
                              fontSize: 29,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                              letterSpacing: -0.5,
                              color: txt,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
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
              const SizedBox(height: 20),

              // Primary Pill CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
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
                          _page == _slides.length - 1 ? 'Choose Your University' : 'Next',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            children: [
              const Center(child: BrandMark(size: 62)),
              const SizedBox(height: 14),
              Text(
                'Choose Your University\nto Get Started',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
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
                style: TextStyle(color: mut, fontSize: 13.5, height: 1.5),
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
    final surface = isDark ? const Color(0xFF1A1B1F) : Colors.white;
    final txt = isDark ? const Color(0xFFF5F5F7) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF526277);

    return LiquidTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? uni.accent : (isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0)),
            width: selected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (selected ? uni.accent : Colors.black).withValues(alpha: isDark ? 0.30 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 7),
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
                  colors: uni.gradientColors,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: uni.primary.withValues(alpha: 0.36),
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
                      fontSize: 14.8,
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
                          style: TextStyle(color: mut, fontSize: 12, fontWeight: FontWeight.w600),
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
              child: Icon(Icons.arrow_forward_rounded, size: 18, color: isDark ? uni.accentLight : uni.accent),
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
    const double size = 264;
    const double cx = size / 2;
    const double cy = size / 2;
    final double angle = progress * 2 * math.pi;

    final nodes = [
      (radius: 106.0, offset: 0.0, bg: const Color(0xFF235347), icon: Icons.forum_rounded, text: null),
      (radius: 106.0, offset: 2.1, bg: const Color(0xFF2563EB), icon: Icons.menu_book_rounded, text: null),
      (radius: 106.0, offset: 4.2, bg: const Color(0xFF6B5560), icon: Icons.groups_rounded, text: null),
      (radius: 74.0, offset: 1.05, bg: const Color(0xFF0A1730), icon: null, text: 'ATBU'),
      (radius: 74.0, offset: 3.15, bg: const Color(0xFF3E3239), icon: null, text: 'FUHSA'),
      (radius: 74.0, offset: 5.25, bg: const Color(0xFF051F20), icon: null, text: 'SAZU'),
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
              accent: accent.withValues(alpha: 0.20),
            ),
          ),

          for (final n in nodes)
            Positioned(
              left: cx + n.radius * math.cos(angle + n.offset) - (n.text != null ? 23 : 17),
              top: cy + n.radius * math.sin(angle + n.offset) - (n.text != null ? 23 : 17),
              child: Container(
                width: n.text != null ? 46 : 34,
                height: n.text != null ? 46 : 34,
                decoration: BoxDecoration(
                  color: n.bg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? const Color(0xFF111317) : Colors.white,
                    width: 2.4,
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
                          fontSize: 9.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      )
                    : Icon(n.icon, size: 16, color: Colors.white),
              ),
            ),

          Center(
            child: Container(
              width: 94,
              height: 94,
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
              child: const BrandMark(size: 72),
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

    canvas.drawCircle(center, 52, accentRing);
    canvas.drawCircle(center, 74, ringPaint);
    canvas.drawCircle(center, 106, ringPaint);
    canvas.drawCircle(center, 128, ringPaint..color = color.withValues(alpha: 0.05));
  }

  @override
  bool shouldRepaint(covariant _OrbitalRingsPainter old) => old.color != color || old.accent != accent;
}
