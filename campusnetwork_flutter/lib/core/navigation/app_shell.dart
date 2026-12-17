import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/landing_screen.dart';
import '../../features/feed/create_post_modals.dart';
import '../../features/feed/feed_screen.dart';
import '../models/models.dart';
import '../motion/liquid_motion.dart';
import '../network/api_client.dart';
import '../theme/app_theme.dart';
import '../theme/clay_system.dart';
import '../university/university_provider.dart';
import '../widgets/morphism_widgets.dart';
import 'scroll_chrome.dart';

/// AppShell (v2):
/// - Liquid-Glass Floating TopBar (TOP NAVBAR ref): ONLY Logo + CampusNetwork + Hamburger (Search icon REMOVED!)
/// - Curved Notched BottomBar (NAVIGATION BAR ref): Feed | Library | [ + FAB -> Post / Poll / Search ] | SUG | Me (unread dot)
/// - Smooth coordinated Hide-on-Scroll for BOTH bars (zero setState per scroll tick!)
/// - Hamburger Drawer with live TRENDING NOW + Dark/Light Mode switch + Sign Out
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final AnimationController _fabCtrl;
  bool _fabOpen = false;
  int _lastSeenNotifId = 0;
  NotificationItem? _bannerNotif;
  Timer? _bannerTimer;
  static bool _checkedAppUpdate = false;
  static const int _kCurrentAppBuild = 3;

  @override
  void initState() {
    super.initState();
    _fabCtrl = AnimationController.unbounded(vsync: this, value: 0);
    if (!_checkedAppUpdate) {
      _checkedAppUpdate = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkForAppUpdate());
    }
  }

  Future<void> _checkForAppUpdate() async {
    try {
      final res = await ref.read(apiClientProvider).dio.get('/app-version/');
      if (!mounted || res.data is! Map) return;
      final data = Map<String, dynamic>.from(res.data as Map);
      final latestBuild = (data['latest_build'] as num?)?.toInt() ?? 0;
      final apkUrl = (data['apk_url'] ?? '').toString().trim();
      final version = (data['latest_version'] ?? '').toString().trim();
      final notes = (data['release_notes'] ?? '').toString().trim();
      final force = data['force_update'] == true;
      if (latestBuild > _kCurrentAppBuild && apkUrl.isNotEmpty) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: !force,
          builder: (ctx) {
            final cn = ctx.cn;
            return AlertDialog(
              backgroundColor: cn.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: Row(
                children: [
                  Icon(Icons.system_update_rounded, color: cn.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      version.isNotEmpty ? 'Update Available (v$version)' : 'App Update Available',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: cn.textPrimary),
                    ),
                  ),
                ],
              ),
              content: Text(
                notes.isNotEmpty
                    ? notes
                    : 'A newer version of CampusNetwork is ready with improvements and fixes. Download the latest APK to stay up to date.',
                style: TextStyle(color: cn.textSecondary, fontSize: 13.5, height: 1.45),
              ),
              actions: [
                if (!force)
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text('Later', style: TextStyle(color: cn.textMuted, fontWeight: FontWeight.w700)),
                  ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.tryParse(apkUrl);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                    if (!force && ctx.mounted) Navigator.of(ctx).pop();
                  },
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: const Text('Download Update'),
                ),
              ],
            );
          },
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _fabCtrl.dispose();
    super.dispose();
  }

  void _showInAppNotificationBanner(NotificationItem n) {
    _bannerTimer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _bannerNotif = n);
    _bannerTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _bannerNotif = null);
    });
  }

  void _openNotifLink(NotificationItem n) {
    _bannerTimer?.cancel();
    setState(() => _bannerNotif = null);
    ref.read(notificationsProvider.notifier).markRead(n.id);
    if (n.link.startsWith('/q/')) {
      final qid = n.link.replaceFirst('/q/', '').split('?').first.trim();
      if (qid.isNotEmpty) {
        context.push('/question/$qid');
        return;
      }
    }
    if (n.link.startsWith('/chats')) {
      context.push('/chats');
    } else if (n.link.startsWith('/communities/')) {
      context.push('/community/${n.link.replaceFirst('/communities/', '')}');
    } else if (n.link.startsWith('/ads')) {
      context.push('/ads');
    } else {
      context.push('/notifications');
    }
  }

  void _toggleFab([bool? force]) {
    final next = force ?? !_fabOpen;
    if (next == _fabOpen) return;
    HapticFeedback.lightImpact();
    setState(() => _fabOpen = next);
    _fabCtrl.animateWith(SpringSimulation(LiquidSprings.bouncy, _fabCtrl.value, next ? 1.0 : 0.0, 0));
  }

  void _openCreatePost() {
    _toggleFab(false);
    if (ref.read(authProvider).user == null) {
      showAuthSheet(context);
      return;
    }
    showAskNetworkModal(context);
  }

  void _openCreatePoll() {
    _toggleFab(false);
    if (ref.read(authProvider).user == null) {
      showAuthSheet(context);
      return;
    }
    showCreatePollModal(context);
  }

  void _openSearch() {
    _toggleFab(false);
    context.push('/search');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final unread = ref.watch(unreadNotificationsCountProvider);
    final user = ref.watch(authProvider.select((s) => s.user));
    final uni = ref.watch(activeUniversityProvider);
    final chromeCtrl = ref.watch(chromeVisibilityProvider);
    final idx = widget.navigationShell.currentIndex;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 20;

    // Real-time in-app floating notification toast whenever a brand-new unread notification arrives
    ref.listen<List<NotificationItem>>(notificationsProvider, (prev, next) {
      if (next.isEmpty) return;
      final newest = next.first;
      if (_lastSeenNotifId == 0) {
        _lastSeenNotifId = newest.id;
        return;
      }
      if (newest.id > _lastSeenNotifId && !newest.read) {
        _lastSeenNotifId = newest.id;
        _showInAppNotificationBanner(newest);
      } else if (newest.id > _lastSeenNotifId) {
        _lastSeenNotifId = newest.id;
      }
    });

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: c.background,
      endDrawer: _HamburgerDrawer(
        user: user,
        unread: unread,
        onSelectTrending: (discovery, title) {
          chromeCtrl.show();
          widget.navigationShell.goBranch(0, initialLocation: true);
          ref.read(feedProvider.notifier).load(
                discovery: discovery,
                discoveryLabel: title,
                clearDiscovery: false,
              );
        },
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) => chromeCtrl.handleScroll(n, keyboardOpen: keyboardOpen || _fabOpen),
        child: Stack(
          children: [
            // Main Screen Content with smooth fade + lift transition when switching tabs
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<int>(idx),
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, child) => Opacity(
                    opacity: (0.25 + 0.75 * t).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - t)),
                      child: Transform.scale(
                        scale: 0.985 + 0.015 * t,
                        child: child,
                      ),
                    ),
                  ),
                  child: widget.navigationShell,
                ),
              ),
            ),

            // Animated In-App Push Notification Banner Overlay
            if (_bannerNotif != null)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 10,
                left: 14,
                right: 14,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (_, val, child) => Transform.translate(
                    offset: Offset(0, -24 * (1 - val)),
                    child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
                  ),
                  child: LiquidTap(
                    onTap: () => _openNotifLink(_bannerNotif!),
                    child: GlassContainer(
                      radius: 22,
                      sigma: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          ClayIconPill(icon: Icons.notifications_active_rounded, color: c.accent, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'New Notification',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c.accent),
                                ),
                                Text(
                                  _bannerNotif!.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
                            onPressed: () {
                              _bannerTimer?.cancel();
                              setState(() => _bannerNotif = null);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Liquid-Glass Floating Top Navbar — shown ONLY on Feed (hidden on Library, SUG & Me so it never obstructs!)
            if (idx == 0)
              Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 14,
              right: 14,
              child: ValueListenableBuilder<bool>(
                valueListenable: chromeCtrl,
                builder: (_, visible, child) => AnimatedSlide(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  offset: visible ? Offset.zero : const Offset(0, -1.6),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: visible ? 1.0 : 0.0,
                    child: IgnorePointer(ignoring: !visible, child: child),
                  ),
                ),
                child: GlassContainer(
                  radius: 28,
                  sigma: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      LiquidTap(
                        onTap: () {
                          chromeCtrl.show();
                          widget.navigationShell.goBranch(0, initialLocation: idx == 0);
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 1),
                          child: BrandMark(size: 40),
                        ),
                      ),
                      const Spacer(),
                      LiquidTap(
                        onTap: () {
                          if (user != null && !user.isOgAdmin) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Signed in under ${uni.shortName}. Sign out to switch universities.'),
                              ),
                            );
                          } else {
                            context.push('/choose-university');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: c.accent.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                uni.shortName,
                                style: TextStyle(color: c.accent, fontWeight: FontWeight.w900, fontSize: 11.5),
                              ),
                              if (user == null || user.isOgAdmin) ...[
                                const SizedBox(width: 2),
                                Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: c.accent),
                              ],
                            ],
                          ),
                        ),
                      ),
                      LiquidTap(
                        onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (user != null)
                              UserAvatar(
                                url: user.avatarUrl,
                                initials: user.av,
                                bgHex: user.bg,
                                size: 40,
                              )
                            else
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: c.surfaceMuted.withValues(alpha: 0.85),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.person_rounded, size: 21, color: c.textPrimary),
                              ),
                            if (user != null && unread > 0)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: c.danger,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: c.surface, width: 1.8),
                                  ),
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

            // Scrim when central 3-action menu is open
            if (_fabOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggleFab(false),
                  child: Container(color: c.scrim),
                ),
              ),

            // Curved Notched Bottom Navigation Bar (NAVIGATION BAR ref) + Central FAB
            Positioned(
              left: 14,
              right: 14,
              bottom: MediaQuery.paddingOf(context).bottom + 10,
              child: ValueListenableBuilder<bool>(
                valueListenable: chromeCtrl,
                builder: (_, visible, child) => AnimatedSlide(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  offset: visible || _fabOpen ? Offset.zero : const Offset(0, 1.8),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: visible || _fabOpen ? 1.0 : 0.0,
                    child: IgnorePointer(ignoring: !visible && !_fabOpen, child: child),
                  ),
                ),
                child: SizedBox(
                  height: 92,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    clipBehavior: Clip.none,
                    children: [
                      // Concave Notched Bottom Bar Shape with Soft-Rim Rich Surface & Stretching Liquid Pill
                      RepaintBoundary(
                        child: ClipPath(
                          clipper: _NotchedNavClipper(),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                            child: CustomPaint(
                              painter: _NotchedNavPainter(
                                base: c.surfaceElevated,
                                isDark: context.isDark,
                              ),
                              child: SizedBox(
                                height: 68,
                                width: double.infinity,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: LayoutBuilder(
                                    builder: (navCtx, box) {
                                      // Stretching liquid pill indicator gliding smoothly across 4 tabs
                                      final sideW = (box.maxWidth - 72) / 2;
                                      final tabW = sideW / 2;
                                      final pillW = (tabW - 10).clamp(44.0, 74.0);
                                      final double pillLeft = switch (idx) {
                                        0 => (tabW - pillW) / 2,
                                        1 => tabW + (tabW - pillW) / 2,
                                        2 => sideW + 72 + (tabW - pillW) / 2,
                                        _ => sideW + 72 + tabW + (tabW - pillW) / 2,
                                      };
                                      return Stack(
                                        alignment: Alignment.centerLeft,
                                        children: [
                                          AnimatedPositioned(
                                            duration: LiquidSprings.reducedMotion(navCtx)
                                                ? const Duration(milliseconds: 120)
                                                : const Duration(milliseconds: 300),
                                            curve: const Cubic(0.34, 1.38, 0.64, 1.0),
                                            left: pillLeft,
                                            top: 10,
                                            bottom: 10,
                                            width: pillW,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: c.accentSoft,
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              _NavTab(
                                                icon: Icons.article_outlined,
                                                activeIcon: Icons.article_rounded,
                                                label: 'Feed',
                                                active: idx == 0,
                                                onTap: () {
                                                  _toggleFab(false);
                                                  chromeCtrl.show();
                                                  widget.navigationShell.goBranch(0, initialLocation: idx == 0);
                                                },
                                              ),
                                              _NavTab(
                                                icon: Icons.menu_book_outlined,
                                                activeIcon: Icons.menu_book_rounded,
                                                label: 'Library',
                                                active: idx == 1,
                                                onTap: () {
                                                  _toggleFab(false);
                                                  chromeCtrl.show();
                                                  widget.navigationShell.goBranch(1, initialLocation: idx == 1);
                                                },
                                              ),
                                              const SizedBox(width: 72),
                                              _NavTab(
                                                icon: Icons.people_outline_rounded,
                                                activeIcon: Icons.people_rounded,
                                                label: 'SUG',
                                                active: idx == 2,
                                                onTap: () {
                                                  _toggleFab(false);
                                                  chromeCtrl.show();
                                                  widget.navigationShell.goBranch(2, initialLocation: idx == 2);
                                                },
                                              ),
                                              _NavTab(
                                                icon: Icons.person_outline_rounded,
                                                activeIcon: Icons.person_rounded,
                                                label: 'Me',
                                                active: idx == 3,
                                                hasUnread: unread > 0,
                                                onTap: () {
                                                  _toggleFab(false);
                                                  chromeCtrl.show();
                                                  widget.navigationShell.goBranch(3, initialLocation: idx == 3);
                                                },
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Central Claymorphic Floating Action Button nestled inside the concave notch
                      Positioned(
                        bottom: 30,
                        child: LiquidTap(
                          onTap: () => _toggleFab(),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: ClayDecorations.button(
                              context,
                              color: c.accent,
                              radius: 999,
                            ),
                            child: AnimatedBuilder(
                              animation: _fabCtrl,
                              builder: (_, child) => Transform.rotate(angle: _fabCtrl.value * 0.785398, child: child),
                              child: const Icon(Icons.add_rounded, size: 29, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3 Expandable Radial Actions positioned directly on top of the scrim
            // with REAL layout bounds (no Transform.translate hit-test mismatch!)
            if (_fabOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + 102,
                child: AnimatedBuilder(
                  animation: _fabCtrl,
                  builder: (_, child) {
                    final v = _fabCtrl.value.clamp(0.0, 1.08);
                    return Opacity(
                      opacity: v.clamp(0.0, 1.0),
                      child: Transform.scale(scale: (0.7 + 0.3 * v).clamp(0.6, 1.05), child: child),
                    );
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _FabActionPill(
                        icon: Icons.edit_rounded,
                        label: 'Post',
                        color: c.accent,
                        onTap: _openCreatePost,
                      ),
                      const SizedBox(width: 24),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: _FabActionPill(
                          icon: Icons.bar_chart_rounded,
                          label: 'Poll',
                          color: const Color(0xFF00BA7C),
                          onTap: _openCreatePoll,
                        ),
                      ),
                      const SizedBox(width: 24),
                      _FabActionPill(
                        icon: Icons.search_rounded,
                        label: 'Search',
                        color: const Color(0xFF8B5CF6),
                        onTap: _openSearch,
                      ),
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

class _NotchedNavClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _buildNotchedPath(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _NotchedNavPainter extends CustomPainter {
  _NotchedNavPainter({required this.base, required this.isDark});
  final Color base;
  final bool isDark;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _rimPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.35
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildNotchedPath(size);
    final rect = Offset.zero & size;
    final topFill = Color.lerp(base, Colors.white, isDark ? 0.05 : 0.42)!
        .withValues(alpha: isDark ? 0.90 : 0.93);
    final botFill = Color.lerp(base, isDark ? Colors.black : const Color(0xFFDCE5F2), isDark ? 0.14 : 0.16)!
        .withValues(alpha: isDark ? 0.92 : 0.94);

    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [topFill, botFill],
    ).createShader(rect);
    canvas.drawPath(path, _fillPaint);

    // Soft-Rim directional gradient stroke (bright top-left -> fading sides -> faint bottom-right echo)
    final hiAlpha = isDark ? 0.30 : 0.85;
    _rimPaint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: hiAlpha),
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: hiAlpha * 0.42),
      ],
      stops: const [0.0, 0.38, 0.72, 1.0],
    ).createShader(rect);
    canvas.drawPath(path, _rimPaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedNavPainter old) => old.base != base || old.isDark != isDark;
}

Path _buildNotchedPath(Size size) {
  final w = size.width;
  final h = size.height;
  final r = 28.0;
  final mid = w / 2;
  final path = Path()
    ..moveTo(r, 0)
    ..lineTo(mid - 50, 0)
    ..cubicTo(mid - 26, 0, mid - 26, 30, mid, 30)
    ..cubicTo(mid + 26, 30, mid + 26, 0, mid + 50, 0)
    ..lineTo(w - r, 0)
    ..quadraticBezierTo(w, 0, w, r)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..lineTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..close();
  return path;
}

class _FabActionPill extends StatelessWidget {
  const _FabActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: ClayDecorations.button(
                  context,
                  color: color,
                  radius: 999,
                ),
                child: Icon(icon, color: Colors.white, size: 23),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xE60B1220), borderRadius: BorderRadius.circular(99)),
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800, decoration: TextDecoration.none),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.hasUnread = false,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final bool hasUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    return Expanded(
      child: LiquidTap(
        scaleDown: 0.88,
        onTap: onTap,
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: active ? 14 : 6, vertical: 4),
                decoration: BoxDecoration(
                  color: active ? c.accent.withValues(alpha: 0.16) : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      scale: active ? 1.12 : 1.0,
                      child: Icon(active ? activeIcon : icon, size: 22, color: active ? c.accent : c.textSecondary),
                    ),
                    if (hasUnread)
                      Positioned(
                        top: -2,
                        right: -4,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: c.danger,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.surface, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w600,
                  color: active ? c.accent : c.textSecondary,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HamburgerDrawer extends ConsumerStatefulWidget {
  const _HamburgerDrawer({this.user, required this.unread, required this.onSelectTrending});
  final dynamic user;
  final int unread;
  final void Function(String discovery, String title) onSelectTrending;

  @override
  ConsumerState<_HamburgerDrawer> createState() => _HamburgerDrawerState();
}

class _HamburgerDrawerState extends ConsumerState<_HamburgerDrawer> {
  List<Map<String, dynamic>> _trending = [];

  @override
  void initState() {
    super.initState();
    _loadTrending();
  }

  Future<void> _loadTrending() async {
    try {
      final res = await ref.read(apiClientProvider).dio.get('/questions/trending-topics/');
      if (mounted && res.data is List) {
        setState(() => _trending = (res.data as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cn;
    final dark = context.isDark;
    final uni = ref.watch(activeUniversityProvider);
    final items = [
      (Icons.explore_outlined, 'Communities', '/communities'),
      (Icons.chat_bubble_outline_rounded, 'SUG Chats', '/chats'),
      (Icons.campaign_outlined, 'Place Ads', '/ads'),
      (Icons.school_outlined, 'SUG Access', '/apply-sug'),
      (Icons.info_outline_rounded, 'About, Help & Privacy', '/about'),
    ];

    return Drawer(
      backgroundColor: c.background,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const BrandMark(size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CampusNetwork', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c.textPrimary)),
                        Text('${uni.shortName} · ${uni.location}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  IconButton(icon: Icon(Icons.close, color: c.textSecondary), onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
            if (widget.user == null || (widget.user is CNUser && (widget.user as CNUser).isOgAdmin))
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: LiquidTap(
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/choose-university');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.accent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 18, color: c.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Switch University (${uni.shortName})',
                            style: TextStyle(color: c.accent, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 17, color: c.accent),
                      ],
                    ),
                  ),
                ),
              ),
            Divider(height: 1, color: c.divider),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  for (final it in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LiquidTap(
                        onTap: () {
                          Navigator.of(context).pop();
                          context.push(it.$3);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              Icon(it.$1, size: 19, color: c.accent),
                              const SizedBox(width: 12),
                              Expanded(child: Text(it.$2, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: c.textPrimary))),
                              Icon(Icons.chevron_right_rounded, size: 18, color: c.textSecondary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_trending.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.trending_up_rounded, size: 16, color: c.accent),
                        const SizedBox(width: 6),
                        Text('TRENDING NOW', style: TextStyle(color: c.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (int i = 0; i < _trending.take(4).length; i++) ...[
                      LiquidTap(
                        onTap: () {
                          Navigator.of(context).pop();
                          final title = (_trending[i]['title'] ?? '').toString();
                          final discovery = (_trending[i]['discovery'] ?? title).toString();
                          widget.onSelectTrending(discovery, title);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text('${i + 1}', style: TextStyle(color: c.accent, fontWeight: FontWeight.w900, fontSize: 15)),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text((_trending[i]['title'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: c.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(
                                      _trending[i]['engagements'] != null
                                          ? '${_trending[i]['engagements']} engagements · ${_trending[i]['post_count'] ?? 1} post${(_trending[i]['post_count'] ?? 1) == 1 ? '' : 's'} · ${_trending[i]['dept'] ?? 'Campus'}'
                                          : '${_trending[i]['dept'] ?? 'General'} · ${_trending[i]['answers'] ?? 0} answers · Explore topic →',
                                      style: TextStyle(color: c.textSecondary, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: c.divider),
                    ],
                  ],
                ],
              ),
            ),

            // Bottom Dark/Light Mode + Sign Out Row (matching reference drawer!)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.divider))),
              child: Row(
                children: [
                  Expanded(
                    child: LiquidTap(
                      onTap: () => ref.read(themeModeProvider.notifier).toggleDarkLight(dark),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.divider),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 17, color: c.textPrimary),
                            const SizedBox(width: 6),
                            Text(dark ? 'Light Mode' : 'Dark Mode', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: c.textPrimary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.user != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: LiquidTap(
                        onTap: () async {
                          Navigator.of(context).pop();
                          await ref.read(authProvider.notifier).logout();
                          if (context.mounted) context.go('/landing');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: c.dangerSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.danger.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded, size: 17, color: c.danger),
                              const SizedBox(width: 6),
                              Text('Sign Out', style: TextStyle(color: c.danger, fontWeight: FontWeight.w800, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
