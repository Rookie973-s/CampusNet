import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/motion/liquid_motion.dart';
import '../../core/motion/motion.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/clay_system.dart';
import '../../core/widgets/cn_pull_to_refresh.dart';
import '../../core/widgets/morphism_widgets.dart';
import '../../core/widgets/section_landings.dart';
import '../../core/widgets/skeleton_widgets.dart';
import '../auth/auth_provider.dart';
import '../auth/landing_screen.dart';

/// Meet the SUG — Horizontal snapping PageView carousel with smooth
/// scroll-driven scale/parallax (matching SUG video reference) + Popular strip.
class SugScreen extends ConsumerStatefulWidget {
  const SugScreen({super.key});

  @override
  ConsumerState<SugScreen> createState() => _SugScreenState();
}

class _SugScreenState extends ConsumerState<SugScreen> {
  List<Map<String, dynamic>> _all = [];
  String _dept = 'All';
  bool _loading = true;
  bool _showLanding = false;
  int _activeIdx = 0;
  final List<int> _history = [];
  double _dragX = 0;
  bool _dragging = false;
  int _flyDir = 0;

  @override
  void initState() {
    super.initState();
    _checkLanding();
    _load();
    Future.microtask(() => ref.read(departmentsProvider.notifier).ensureLoaded());
  }

  Future<void> _checkLanding() async {
    final uid = ref.read(authProvider).user?.id;
    final show = await shouldShowSectionLanding('sug', uid);
    if (mounted && show) setState(() => _showLanding = true);
  }

  void _dismissLanding() {
    final uid = ref.read(authProvider).user?.id;
    markSectionLandingSeen('sug', uid);
    setState(() => _showLanding = false);
  }

  void _swipeNext(int total, {int dir = -1}) {
    if (total <= 1 || _flyDir != 0) return;
    HapticFeedback.selectionClick();
    setState(() => _flyDir = dir);
    Future.delayed(const Duration(milliseconds: 210), () {
      if (!mounted) return;
      setState(() {
        _history.add(_activeIdx);
        if (_history.length > 24) _history.removeAt(0);
        _activeIdx = (_activeIdx + 1) % total;
        _flyDir = 0;
        _dragX = 0;
      });
    });
  }

  void _undoSwipe(int total) {
    if (total == 0) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (_history.isNotEmpty) {
        _activeIdx = _history.removeLast().clamp(0, total - 1);
      } else if (_activeIdx > 0) {
        _activeIdx--;
      }
      _dragX = 0;
    });
  }

  Future<void> _load() async {
    if (ref.read(authProvider).user == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).dio.get('/staff/');
      final raw = res.data is List ? res.data as List : (res.data['results'] as List? ?? []);
      setState(() => _all = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList());
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _messageRep(Map<String, dynamic> rep) async {
    try {
      final res = await ref.read(apiClientProvider).dio.post(
            '/chats/start/',
            data: {'sug_id': rep['id'], 'message': ''},
          );
      final convoId = (res.data['id'] as num?)?.toInt();
      if (mounted) context.push('/chats', extra: convoId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseApiError(e))));
    }
  }

  void _openRateModal(Map<String, dynamic> rep) {
    int stars = 5;
    final note = TextEditingController();
    AppBottomSheet.show(
      context,
      builder: (sheetCtx) {
        final cn = sheetCtx.cn;
        return StatefulBuilder(
          builder: (ctx, setS) => Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Rate ${rep['name']}',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cn.textPrimary),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int n = 1; n <= 5; n++)
                      IconButton(
                        icon: Icon(
                          n <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                          color: cn.gold,
                          size: 36,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setS(() => stars = n);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ClayTextField(
                  controller: note,
                  hint: 'Share constructive feedback...',
                  prefixIcon: Icons.rate_review_outlined,
                  iconColor: cn.gold,
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                ClayButton(
                  label: 'Submit Rating',
                  color: cn.gold,
                  onTap: () async {
                    try {
                      await ref.read(apiClientProvider).dio.post(
                            '/users/${rep['id']}/rate-sug/',
                            data: {'score': stars, 'comment': note.text.trim()},
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Rating submitted!')),
                        );
                      }
                      _load();
                      Future.microtask(() => ref.read(departmentsProvider.notifier).ensureLoaded());
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(parseApiError(e))));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cn = context.cn;
    final user = ref.watch(authProvider.select((s) => s.user));
    final deptsAsync = ref.watch(departmentsProvider);
    final depts = deptsAsync.valueOrNull ?? const <DepartmentItem>[];
    if (deptsAsync.hasError) {
      Future.microtask(() => ref.read(departmentsProvider.notifier).ensureLoaded());
    }

    if (_showLanding) {
      return SugLandingView(onContinue: _dismissLanding);
    }

    if (user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: MorphismCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_rounded, size: 46, color: cn.gold),
                const SizedBox(height: 10),
                Text('Meet the SUG', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: cn.textPrimary)),
                const SizedBox(height: 6),
                Text(
                  'Sign in to view verified SUG officials, rate their service, and message them directly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cn.textMuted),
                ),
                const SizedBox(height: 14),
                ElevatedButton(onPressed: () => showAuthSheet(context), child: const Text('Sign In')),
              ],
            ),
          ),
        ),
      );
    }

    final filtered = _all.where((s) {
      if (_dept != 'All' && s['dept_name'] != _dept && s['dept'] != _dept) return false;
      return true;
    }).toList();

    final safeIdx = filtered.isEmpty ? 0 : _activeIdx.clamp(0, filtered.length - 1);

    final popular = [...filtered]
      ..sort((a, b) {
        final ra = (a['sug_rating'] as num?)?.toDouble() ?? 0;
        final rb = (b['sug_rating'] as num?)?.toDouble() ?? 0;
        if (rb != ra) return rb.compareTo(ra);
        return ((b['answers'] as num?)?.toInt() ?? 0).compareTo((a['answers'] as num?)?.toInt() ?? 0);
      });

    return CnPullToRefresh(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 130),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Meet the SUG', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cn.textPrimary)),
                      Text('Verified Student Union Government reps', style: TextStyle(color: cn.textMuted, fontSize: 12.5)),
                    ],
                  ),
                ),
                CnPressable(
                  onTap: () => setState(() => _showLanding = true),
                  child: Container(
                    width: 40,
                    height: 40,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: cn.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: cn.borderSubtle),
                    ),
                    child: Icon(Icons.info_outline_rounded, size: 18, color: cn.textMuted),
                  ),
                ),
                LiquidTap(
                  onTap: () => context.push('/apply-sug'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: cn.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Apply for SUG',
                      style: TextStyle(color: cn.accentLight, fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FacultyDropdown(
              options: [
                const DropdownOption(label: 'All Faculties', value: 'All'),
                ...depts.map((d) => DropdownOption(label: d.name, value: d.name, colorHex: d.color)),
              ],
              value: _dept,
              onChanged: (v) {
                setState(() {
                  _dept = v;
                  _activeIdx = 0;
                  _history.clear();
                });
              },
            ),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const SugSkeletonView()
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MorphismCard(
                child: Center(
                  child: Text('No SUG officials found for this faculty.', style: TextStyle(color: cn.textMuted)),
                ),
              ),
            )
          else ...[
            // §7 Fanned overlapping stacked card deck (identical behaviour to website)
            Semantics(
              label: 'SUG card ${safeIdx + 1} of ${filtered.length}',
              child: SizedBox(
                height: 425,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: (_) {
                    if (_flyDir != 0) return;
                    setState(() => _dragging = true);
                  },
                  onHorizontalDragUpdate: (d) {
                    if (!_dragging) return;
                    setState(() => _dragX = (_dragX + d.delta.dx).clamp(-240.0, 240.0));
                  },
                  onHorizontalDragEnd: (d) {
                    if (!_dragging) return;
                    final vx = d.primaryVelocity ?? 0;
                    setState(() => _dragging = false);
                    if (_dragX.abs() > 75 || vx.abs() > 480) {
                      final dir = (_dragX != 0 ? _dragX : -vx) < 0 ? -1 : 1;
                      _swipeNext(filtered.length, dir: dir);
                    } else {
                      setState(() => _dragX = 0);
                    }
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Floating vector icon badges around the stack
                      const Positioned(top: 6, left: 22, child: _SugFloatIcon(Icons.auto_awesome_rounded, Color(0xFFF59E0B))),
                      const Positioned(top: 10, right: 20, child: _SugFloatIcon(Icons.account_balance_rounded, Color(0xFF3B82F6))),
                      const Positioned(bottom: 14, left: 24, child: _SugFloatIcon(Icons.verified_rounded, Color(0xFF10B981))),
                      const Positioned(bottom: 12, right: 24, child: _SugFloatIcon(Icons.star_rounded, Color(0xFF8B5CF6))),

                      for (final depth in [2, 1, 0])
                        if (depth == 0 || filtered.length > depth)
                          Builder(
                            builder: (_) {
                              final idx = (safeIdx + depth) % filtered.length;
                              final isTop = depth == 0;
                              final tx = isTop
                                  ? (_flyDir != 0 ? _flyDir * 390.0 : _dragX)
                                  : (depth == 1 ? 22.0 : -22.0);
                              final ty = isTop ? _dragX.abs() * 0.05 : depth * 10.0;
                              final angle = isTop
                                  ? (_flyDir != 0 ? _flyDir * 0.28 : _dragX * 0.0012)
                                  : (depth == 1 ? 0.11 : -0.11);
                              final scale = isTop ? 1.0 : (depth == 1 ? 0.92 : 0.86);
                              final opacity = isTop
                                  ? (_flyDir != 0 ? 0.0 : 1.0)
                                  : (depth == 1 ? 0.86 : 0.72);
                              final rep = filtered[idx];
                              return AnimatedPositioned(
                                duration: _dragging && isTop
                                    ? Duration.zero
                                    : CnMotion.duration(context, const Duration(milliseconds: 260)),
                                curve: CnMotion.easeOut,
                                left: 28 + tx,
                                right: 28 - tx,
                                top: 10 + ty,
                                child: IgnorePointer(
                                  ignoring: !isTop,
                                  child: AnimatedOpacity(
                                    duration: CnMotion.duration(context, const Duration(milliseconds: 200)),
                                    opacity: opacity,
                                    child: Transform.rotate(
                                      angle: angle,
                                      child: Transform.scale(
                                        scale: scale,
                                        child: SizedBox(
                                          height: 392,
                                          child: _SugHeroCard(
                                            rep: rep,
                                            parallax: isTop ? (_dragX / 240.0).clamp(-1.0, 1.0) : 0.0,
                                            onRate: () => _openRateModal(rep),
                                            onMessage: () => _messageRep(rep),
                                            onTapProfile: () {
                                              final id = (rep['id'] as num?)?.toInt();
                                              if (id != null) context.push('/user/$id');
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Undo / Dots + "X of N" / Next controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CnPressable(
                    enabled: _history.isNotEmpty || safeIdx > 0,
                    onTap: () => _undoSwipe(filtered.length),
                    child: Opacity(
                      opacity: (_history.isNotEmpty || safeIdx > 0) ? 1.0 : 0.4,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: cn.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: cn.borderSubtle),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.undo_rounded, size: 17, color: cn.textPrimary),
                            const SizedBox(width: 6),
                            Text(
                              _history.isNotEmpty ? 'Undo' : 'Prev',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: cn.textPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < math.min(filtered.length, 8); i++)
                            AnimatedContainer(
                              duration: CnMotion.duration(context, const Duration(milliseconds: 220)),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: safeIdx == i ? 20 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: safeIdx == i ? cn.accent : cn.borderBright,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${safeIdx + 1} of ${filtered.length}',
                        style: TextStyle(color: cn.textMuted, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const Spacer(),
                  CnPressable(
                    enabled: filtered.length > 1,
                    onTap: () => _swipeNext(filtered.length, dir: -1),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: cn.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Next', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white)),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 17, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            // Popular / Top-Rated strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text('Popular Officials', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: cn.textPrimary)),
                  const Spacer(),
                  Text('${filtered.length} verified', style: TextStyle(color: cn.textFaint, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: popular.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final rep = popular[i];
                  return LiquidTap(
                    onTap: () {
                      final idx = filtered.indexOf(rep);
                      if (idx >= 0) {
                        setState(() {
                          _history.add(safeIdx);
                          _activeIdx = idx;
                        });
                      }
                    },
                    child: Container(
                      width: 215,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cn.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cn.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            url: normalizeMediaUrl(rep['avatar_url']?.toString()),
                            initials: (rep['av'] ?? 'SG').toString(),
                            bgHex: (rep['bg'] ?? '#1D9BF0').toString(),
                            size: 46,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (rep['name'] ?? '').toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: cn.textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const BadgeRow(isVerifiedStaff: true, size: 13),
                                  ],
                                ),
                                Text(
                                  (rep['title'] ?? 'SUG Official').toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: cn.textMuted, fontSize: 11.5),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.star_rounded, size: 13, color: cn.gold),
                                    const SizedBox(width: 3),
                                    Text(
                                      (rep['sug_ratings_count'] ?? 0) > 0 ? '${rep['sug_rating']}' : 'New',
                                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5, color: cn.textPrimary),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${rep['answers'] ?? 0} ans',
                                      style: TextStyle(color: cn.textFaint, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SugHeroCard extends StatelessWidget {
  const _SugHeroCard({
    required this.rep,
    required this.parallax,
    required this.onRate,
    required this.onMessage,
    required this.onTapProfile,
  });
  final Map<String, dynamic> rep;
  final double parallax;
  final VoidCallback onRate;
  final VoidCallback onMessage;
  final VoidCallback onTapProfile;

  @override
  Widget build(BuildContext context) {
    final cn = context.cn;
    final isDark = context.isDark;
    final bgHex = (rep['bg'] ?? '#1D9BF0').toString();
    final tint = hexToColor(bgHex);
    final ratingCount = (rep['sug_ratings_count'] as num?)?.toInt() ?? 0;
    final rating = (rep['sug_rating'] as num?)?.toDouble() ?? 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: cn.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: cn.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.10),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          children: [
            // Parallax visual banner
            SizedBox(
              height: 152,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(parallax * -24, 0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            tint.withValues(alpha: 0.85),
                            isDark ? const Color(0xFF0A0F1A) : const Color(0xFF1E293B),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Top pill row
                  Positioned(
                    top: 14,
                    left: 14,
                    right: 14,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BadgeRow(isVerifiedStaff: true, size: 13),
                              SizedBox(width: 5),
                              Text('Verified SUG', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (rep['dept_name'] != null || rep['dept'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.42),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              (rep['dept_name'] ?? rep['dept']).toString(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Centered clickable avatar
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: LiquidTap(
                        onTap: onTapProfile,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: UserAvatar(
                                url: normalizeMediaUrl(rep['avatar_url']?.toString()),
                                initials: (rep['av'] ?? 'SG').toString(),
                                bgHex: bgHex,
                                size: 62,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (rep['name'] ?? '').toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                                  ),
                                  Text(
                                    (rep['title'] ?? 'SUG Official').toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5, fontWeight: FontWeight.w600),
                                  ),
                                  if (rep['username'] != null)
                                    Text(
                                      '@${rep['username']}',
                                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Body content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        (rep['bio'] ?? '').toString().isNotEmpty
                            ? rep['bio'].toString()
                            : 'Official Student Union Government representative available to answer campus questions and guide students.',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, height: 1.45, color: cn.textMuted),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: cn.surfaceRecessed, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Row(
                                children: [
                                  for (int n = 1; n <= 5; n++)
                                    Icon(
                                      n <= rating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                                      size: 15,
                                      color: cn.gold,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ratingCount > 0 ? '${rep['sug_rating']} ($ratingCount)' : 'No ratings yet',
                                style: TextStyle(color: cn.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                          Container(width: 1, height: 28, color: cn.borderSubtle),
                          Column(
                            children: [
                              Text('${rep['answers'] ?? 0}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: cn.textPrimary)),
                              Text('Answers', style: TextStyle(color: cn.textMuted, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: LiquidTap(
                            onTap: onRate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white : cn.surfaceHigh,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Rate Official',
                                style: TextStyle(
                                  color: isDark ? Colors.black : cn.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LiquidTap(
                            onTap: onMessage,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: cn.accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Message',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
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
          ],
        ),
      ),
    );
  }
}


class _SugFloatIcon extends StatelessWidget {
  const _SugFloatIcon(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cn = context.cn;
    return IgnorePointer(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: cn.surface,
          shape: BoxShape.circle,
          border: Border.all(color: cn.borderSubtle),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 12, offset: const Offset(0, 5)),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }
}
