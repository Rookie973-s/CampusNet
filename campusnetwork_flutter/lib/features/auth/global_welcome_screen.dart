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

class _IntroSlide {
  const _IntroSlide({
    required this.photo,
    required this.title,
    required this.subtitle,
    required this.eyebrow,
    required this.accent,
  });

  final String photo;
  final String title;
  final String subtitle;
  final String eyebrow;
  final Color accent;
}

const _slides = [
  _IntroSlide(
    photo: 'assets/images/intro-students-1.webp',
    eyebrow: 'YOUR CAMPUS · YOUR COMMUNITY · YOUR CONNECTION',
    title: 'Welcome to\nCampusNetwork',
    subtitle: 'Where students come together to talk, share lecture PDFs, ask questions, and learn from each other in real time.',
    accent: Color(0xFF235347),
  ),
  _IntroSlide(
    photo: 'assets/images/intro-students-2.webp',
    eyebrow: 'ACADEMIC LIBRARY · CAMPUS FEED · POLLS',
    title: 'Ask, Learn &\nGrow Together',
    subtitle: 'Access verified course PDFs, join campus communities, and get answers from peers and SUG representatives.',
    accent: Color(0xFF2563EB),
  ),
  _IntroSlide(
    photo: 'assets/images/intro-students-3.webp',
    eyebrow: 'THREE UNIVERSITIES · ONE SHARED PLATFORM',
    title: 'Your University,\nYour Own Space',
    subtitle: 'Dedicated campus branding, faculties, feeds, and communities tailored separately for ATBU, FUHSA, and SAZU.',
    accent: Color(0xFF6B5560),
  ),
];

/// Global Welcome & University Selection Screen:
/// - Upper hero surface features authentic Nigerian student campus photos behind the orbital rings & icons
/// - Lower curved claymorphic sheet displays the intro copy & 3-university selector (no Skip, no Sign In shortcut)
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
    final sheetBg = isDark ? const Color(0xFF111317) : Colors.white;
    final txt = isDark ? const Color(0xFFF5F5F7) : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF526277);
    final slide = _slides[_page];
    final activePhoto = _showPicker ? _slides[2].photo : slide.photo;

    return Scaffold(
      backgroundColor: sheetBg,
      body: Column(
        children: [
          // Upper Student Photo Hero Surface with Orbital Rings & Icons right on top!
          Expanded(
            flex: _showPicker ? 3 : 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 650),
                  child: Image.asset(
                    activePhoto,
                    key: ValueKey(activePhoto),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                // Soft gradient scrim so student faces stay visible while orbital icons & logo pop
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66060C18),
                        Color(0x8A060C18),
                        Color(0xB3060C18),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      // Top Bar: Back arrow + step badge (NO Skip button)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          children: [
                            if (_showPicker || _page > 0)
                              LiquidTap(
                                onTap: () {
                                  if (_showPicker) {
                                    if (widget.startAtPicker && context.canPop()) {
                                      context.pop();
                                    } else {
                                      setState(() => _showPicker = false);
                                    }
                                  } else {
                                    _pageCtrl.previousPage(
                                      duration: const Duration(milliseconds: 300),
                                      curve: Curves.easeOutCubic,
                                    );
                                  }
                                },
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.36),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                                  ),
                                  child: const Icon(Icons.arrow_back_rounded, size: 19, color: Colors.white),
                                ),
                              )
                            else
                              const SizedBox(width: 38, height: 38),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                              ),
                              child: Text(
                                _showPicker ? 'Bauchi State · 3 Campuses' : '${_page + 1} / ${_slides.length}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: _showPicker
                                ? const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      BrandMark(size: 62),
                                      SizedBox(height: 8),
                                      Text(
                                        'Your Campus · Your Community · Your Connection',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ],
                                  )
                                : AnimatedBuilder(
                                    animation: _orbitCtrl,
                                    builder: (_, __) => _OrbitalHero(
                                      progress: _orbitCtrl.value,
                                      accent: slide.accent,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Curved Lower Claymorphic Sheet
          Expanded(
            flex: _showPicker ? 7 : 5,
            child: Transform.translate(
              offset: const Offset(0, -26),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                  border: Border(
                    top: BorderSide(
                      color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
                      width: 1.4,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 24,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _showPicker
                      ? _buildUniversityPicker(context, isDark: isDark, txt: txt, mut: mut)
                      : _buildIntroBody(context, txt: txt, mut: mut),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroBody(
    BuildContext context, {
    required Color txt,
    required Color mut,
  }) {
    final slide = _slides[_page];
    return Column(
      key: const ValueKey('intro-body'),
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: _slides.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final s = _slides[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(26, 22, 26, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.eyebrow,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: s.accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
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
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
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
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
      children: [
        Text(
          'Choose Your University\nto Get Started',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 25,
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
        const SizedBox(height: 20),
        for (final u in kUniversityList) ...[
          _UniversityCard(
            uni: u,
            isDark: isDark,
            selected: activeCode == u.code && ref.watch(universityProvider).chosen,
            onTap: () => _selectUniversity(u),
          ),
          const SizedBox(height: 13),
        ],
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
    final surface = isDark ? const Color(0xFF1A1B1F) : const Color(0xFFF8FAFC);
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
              color: (selected ? uni.accent : Colors.black).withValues(alpha: isDark ? 0.30 : 0.07),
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
  });

  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const double size = 248;
    const double cx = size / 2;
    const double cy = size / 2;
    final double angle = progress * 2 * math.pi;

    final nodes = [
      (radius: 100.0, offset: 0.0, bg: const Color(0xFF235347), icon: Icons.forum_rounded, text: null),
      (radius: 100.0, offset: 2.1, bg: const Color(0xFF2563EB), icon: Icons.menu_book_rounded, text: null),
      (radius: 100.0, offset: 4.2, bg: const Color(0xFF6B5560), icon: Icons.groups_rounded, text: null),
      (radius: 68.0, offset: 1.05, bg: const Color(0xFF0A1730), icon: null, text: 'ATBU'),
      (radius: 68.0, offset: 3.15, bg: const Color(0xFF3E3239), icon: null, text: 'FUHSA'),
      (radius: 68.0, offset: 5.25, bg: const Color(0xFF051F20), icon: null, text: 'SAZU'),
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
              color: Colors.white.withValues(alpha: 0.24),
              accent: Colors.white.withValues(alpha: 0.36),
            ),
          ),
          for (final n in nodes)
            Positioned(
              left: cx + n.radius * math.cos(angle + n.offset) - (n.text != null ? 22 : 16),
              top: cy + n.radius * math.sin(angle + n.offset) - (n.text != null ? 22 : 16),
              child: Container(
                width: n.text != null ? 44 : 32,
                height: n.text != null ? 44 : 32,
                decoration: BoxDecoration(
                  color: n.bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.40),
                      blurRadius: 10,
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
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      )
                    : Icon(n.icon, size: 15, color: Colors.white),
              ),
            ),
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.26), width: 1.4),
              ),
              alignment: Alignment.center,
              child: const BrandMark(size: 66),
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

    canvas.drawCircle(center, 48, accentRing);
    canvas.drawCircle(center, 68, ringPaint);
    canvas.drawCircle(center, 100, ringPaint);
    canvas.drawCircle(center, 120, ringPaint..color = color.withValues(alpha: 0.14));
  }

  @override
  bool shouldRepaint(covariant _OrbitalRingsPainter old) => old.color != color || old.accent != accent;
}
