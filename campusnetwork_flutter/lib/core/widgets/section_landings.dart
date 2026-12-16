import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../motion/motion.dart';
import '../theme/app_theme.dart';
import 'cn_avatar.dart';

/// §17 Single config flag:
/// - false (default): each landing (SUG, Library, Communities) shows once per account,
///   with Skip + an info (ⓘ) button to revisit anytime.
/// - true: shows on every visit.
const bool kShowLandingsEveryVisit = false;

String _landingKey(String section, Object? userId) =>
    'cn_landing_seen_${section}_${userId ?? "guest"}';

Future<bool> shouldShowSectionLanding(String section, Object? userId) async {
  if (kShowLandingsEveryVisit) return true;
  final prefs = await SharedPreferences.getInstance();
  return !(prefs.getBool(_landingKey(section, userId)) ?? false);
}

Future<void> markSectionLandingSeen(String section, Object? userId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_landingKey(section, userId), true);
}

/* ═══════════════════════════════════════════════════════════════════════════
   §6 SUG LANDING — Dark canvas, stacked chat-bubble cluster with avatars,
   3 slides, Continue + Skip only (NO Apple/Google/Discord buttons)
   ═══════════════════════════════════════════════════════════════════════════ */

class _SugSlideData {
  const _SugSlideData({
    required this.headline,
    required this.sub,
    required this.bubbles,
  });
  final String headline;
  final String sub;
  final List<_ChatBubbleData> bubbles;
}

class _ChatBubbleData {
  const _ChatBubbleData({
    required this.avatar,
    required this.name,
    required this.msg,
    this.badge,
    this.alignRight = false,
  });
  final String avatar;
  final String name;
  final String msg;
  final String? badge;
  final bool alignRight;
}

const _sugSlides = [
  _SugSlideData(
    headline: 'Meet your SUG',
    sub: "Know the Students' Union Government officials who represent your campus.",
    bubbles: [
      _ChatBubbleData(
        avatar: CnSceneAvatars.sug,
        name: 'SUG President',
        msg: 'Welcome! Our office is open to every student.',
        badge: '❤️ 12',
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.female,
        name: 'Amina · 300L',
        msg: 'When is the portal closing for course reg?',
        alignRight: true,
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.glasses,
        name: 'Welfare Officer',
        msg: 'Extended till Friday — check the notice board!',
        badge: '👍 8',
      ),
    ],
  ),
  _SugSlideData(
    headline: 'Swipe through your representatives',
    sub: 'Browse cards, check roles and ratings, tap any card for full details.',
    bubbles: [
      _ChatBubbleData(
        avatar: CnSceneAvatars.sug,
        name: 'Faculty Rep',
        msg: 'Verified SUG badge on every official profile.',
        badge: '⭐ 4.9',
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.wave,
        name: 'Ibrahim · 200L',
        msg: 'Love how easy it is to find our faculty rep!',
        alignRight: true,
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.female,
        name: 'Director of Academics',
        msg: 'Swipe left/right or tap to view our full office bio.',
        badge: '🔥 5',
      ),
    ],
  ),
  _SugSlideData(
    headline: 'Rate and engage',
    sub: 'Share your experience and reach the right office.',
    bubbles: [
      _ChatBubbleData(
        avatar: CnSceneAvatars.glasses,
        name: 'Student Voice',
        msg: 'Rated 5 stars — resolved our hostel water issue fast!',
        badge: '⭐ 5.0',
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.sug,
        name: 'PRO · SUG',
        msg: 'Message any official directly inside Campus Network.',
        alignRight: true,
      ),
      _ChatBubbleData(
        avatar: CnSceneAvatars.wave,
        name: 'Direct Office Chat',
        msg: 'Transparent feedback that keeps leadership accountable.',
        badge: '👍 14',
      ),
    ],
  ),
];

class SugLandingView extends StatefulWidget {
  const SugLandingView({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<SugLandingView> createState() => _SugLandingViewState();
}

class _SugLandingViewState extends State<SugLandingView> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final slide = _sugSlides[_step];
    final isLast = _step == _sugSlides.length - 1;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A103D), Color(0xFF110A29), Color(0xFF0B071C)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: const Text(
                      "Students' Union Government",
                      style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const Spacer(),
                  CnPressable(
                    onTap: widget.onContinue,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text('Skip', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: CnMotion.duration(context, const Duration(milliseconds: 280)),
                child: Column(
                  key: ValueKey(_step),
                  children: [
                    for (int i = 0; i < slide.bubbles.length; i++) ...[
                      _SugBubbleCard(data: slide.bubbles[i]),
                      if (i < slide.bubbles.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: CnMotion.duration(context, const Duration(milliseconds: 240)),
                child: Column(
                  key: ValueKey('copy-$_step'),
                  children: [
                    Text(
                      slide.headline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      slide.sub,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 14.5, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_sugSlides.length, (i) {
                  final on = i == _step;
                  return AnimatedContainer(
                    duration: CnMotion.duration(context, const Duration(milliseconds: 220)),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: on ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: on ? Colors.white : Colors.white.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              CnPressable(
                onTap: () {
                  if (isLast) {
                    widget.onContinue();
                  } else {
                    setState(() => _step++);
                  }
                },
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.fromLTRB(26, 0, 10, 0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isLast ? 'Meet the SUG' : 'Continue',
                        style: const TextStyle(color: Color(0xFF130D2E), fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(color: Color(0xFFEDE9FE), shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF130D2E), size: 19),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SugBubbleCard extends StatelessWidget {
  const _SugBubbleCard({required this.data});
  final _ChatBubbleData data;

  @override
  Widget build(BuildContext context) {
    final av = ClipOval(
      child: Image.asset(data.avatar, width: 42, height: 42, fit: BoxFit.cover),
    );
    final textCol = Expanded(
      child: Column(
        crossAxisAlignment: data.alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(data.name, style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 2),
          Text(
            data.msg,
            textAlign: data.alignRight ? TextAlign.right : TextAlign.left,
            style: const TextStyle(color: Color(0xFF475569), fontSize: 12, height: 1.35),
          ),
        ],
      ),
    );

    return Transform.rotate(
      angle: data.alignRight ? 0.032 : -0.032,
      child: Padding(
        padding: EdgeInsets.only(left: data.alignRight ? 18 : 0, right: data.alignRight ? 0 : 18),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Row(
                children: data.alignRight
                    ? [textCol, const SizedBox(width: 10), av]
                    : [av, const SizedBox(width: 10), textCol],
              ),
            ),
            if (data.badge != null)
              Positioned(
                bottom: -10,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE7F3),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 10)],
                  ),
                  child: Text(data.badge!, style: const TextStyle(color: Color(0xFF9D174D), fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/* ═══════════════════════════════════════════════════════════════════════════
   §8 LIBRARY (PDF) LANDING — Coloured arcs + student-with-books avatar +
   curved white/dark bottom sheet + interactive Slide-to-Continue pill
   ═══════════════════════════════════════════════════════════════════════════ */

class LibraryLandingView extends StatefulWidget {
  const LibraryLandingView({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<LibraryLandingView> createState() => _LibraryLandingViewState();
}

class _LibraryLandingViewState extends State<LibraryLandingView> {
  double _dragX = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final topBg = isDark ? const Color(0xFF121722) : const Color(0xFFFAF8F5);
    final sheetBg = isDark ? const Color(0xFF181F2D) : Colors.white;
    final txt = isDark ? Colors.white : const Color(0xFF0F172A);
    final mut = isDark ? const Color(0xFF94A3B8) : const Color(0xFF526277);

    return Container(
      color: topBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned(
                    bottom: -95,
                    child: Container(
                      width: 360,
                      height: 360,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF86EFAC).withValues(alpha: 0.72), width: 22),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -75,
                    child: Container(
                      width: 290,
                      height: 290,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFDBA74).withValues(alpha: 0.72), width: 20),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: sheetBg, width: 6),
                      ),
                      child: const CnIllustratedAvatar(
                        assetPath: CnSceneAvatars.books,
                        size: 206,
                        discColor: Color(0xFFFEF3C7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, -8)),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'Your campus library,\nin your pocket.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: txt,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Download course PDFs, past questions and study materials shared by students on your campus.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: mut, fontSize: 14.5, height: 1.5),
                    ),
                    const Spacer(),
                    // Interactive slide-to-continue pill (accessible tap works too)
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final maxSlide = (constraints.maxWidth - 64).clamp(100.0, 320.0);
                        final progress = (_dragX / maxSlide).clamp(0.0, 1.0);
                        return Semantics(
                          button: true,
                          label: 'Continue to Campus Library',
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              widget.onContinue();
                            },
                            onHorizontalDragUpdate: (d) {
                              setState(() => _dragX = (_dragX + d.delta.dx).clamp(0.0, maxSlide));
                            },
                            onHorizontalDragEnd: (_) {
                              if (_dragX >= maxSlide * 0.6) {
                                HapticFeedback.mediumImpact();
                                widget.onContinue();
                              } else {
                                setState(() => _dragX = 0);
                              }
                            },
                            child: Container(
                              height: 62,
                              width: double.infinity,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Opacity(
                                    opacity: (1.0 - progress).clamp(0.25, 1.0),
                                    child: Text(
                                      'Continue',
                                      style: TextStyle(color: txt, fontWeight: FontWeight.w800, fontSize: 15.5),
                                    ),
                                  ),
                                  Positioned(
                                    right: 18,
                                    child: Icon(Icons.keyboard_double_arrow_right_rounded, color: mut, size: 22),
                                  ),
                                  Positioned(
                                    left: _dragX,
                                    child: Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 12, offset: const Offset(0, 4)),
                                        ],
                                      ),
                                      child: const Icon(Icons.check_rounded, color: Color(0xFF0F172A), size: 22),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ═══════════════════════════════════════════════════════════════════════════
   §9 COMMUNITIES LANDING — Soft gradient, group avatar, floating badges,
   highlighted word ("people"), Skip + Explore communities pill, dots
   ═══════════════════════════════════════════════════════════════════════════ */

class CommunitiesLandingView extends StatelessWidget {
  const CommunitiesLandingView({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final txt = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E1B4B);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF1B1734), Color(0xFF141226), Color(0xFF0F1424)]
              : const [Color(0xFFF5F3FF), Color(0xFFEDE9FE), Color(0xFFE0E7FF)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              SizedBox(
                height: 270,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 6),
                      ),
                      child: const CnIllustratedAvatar(
                        assetPath: CnSceneAvatars.communityGroup,
                        size: 210,
                        discColor: Color(0xFFF3E8FF),
                      ),
                    ),
                    const Positioned(
                      top: 8,
                      left: 6,
                      child: _InterestChip(label: 'Tech', bg: Color(0xFFDBEAFE), fg: Color(0xFF1D4ED8), angle: -0.09),
                    ),
                    const Positioned(
                      top: 14,
                      right: 4,
                      child: _InterestChip(label: 'Foodies', bg: Color(0xFFFCE7F3), fg: Color(0xFFBE185D), angle: 0.09),
                    ),
                    const Positioned(
                      bottom: 12,
                      left: 2,
                      child: _InterestChip(label: 'Football Fans', bg: Color(0xFFDCFCE7), fg: Color(0xFF15803D), angle: 0.06),
                    ),
                    const Positioned(
                      bottom: 8,
                      right: 2,
                      child: _InterestChip(label: 'Study Groups', bg: Color(0xFFFEF3C7), fg: Color(0xFFB45309), angle: -0.07),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    'Find your',
                    style: TextStyle(color: txt, fontSize: 33, fontWeight: FontWeight.w900, letterSpacing: -0.6),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFF818CF8), borderRadius: BorderRadius.circular(12)),
                    child: const Text(
                      'people',
                      style: TextStyle(color: Colors.white, fontSize: 33, fontWeight: FontWeight.w900, letterSpacing: -0.6),
                    ),
                  ),
                  Text(
                    '.',
                    style: TextStyle(color: txt, fontSize: 33, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Join communities for tech, food, football and more — or start your own.',
                style: TextStyle(color: txt.withValues(alpha: 0.8), fontSize: 15, height: 1.5),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 8,
                    decoration: BoxDecoration(color: txt, borderRadius: BorderRadius.circular(999)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: txt.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(999)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: txt.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(999)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  CnPressable(
                    onTap: onContinue,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.24)),
                      ),
                      alignment: Alignment.center,
                      child: Text('Skip', style: TextStyle(color: txt, fontWeight: FontWeight.w800, fontSize: 14.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CnPressable(
                      onTap: onContinue,
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDBA74),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.24), blurRadius: 18, offset: const Offset(0, 8)),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Explore communities',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Color(0xFF1E1B4B), fontWeight: FontWeight.w900, fontSize: 14.5),
                              ),
                            ),
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(color: Color(0xFF1E1B4B), shape: BoxShape.circle),
                              child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({required this.label, required this.bg, required this.fg, required this.angle});
  final String label;
  final Color bg;
  final Color fg;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
      ),
    );
  }
}
