import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/models/models.dart';
import '../../core/network/api_client.dart';
import '../../core/university/university_provider.dart';

const _notifChannel = MethodChannel('ng.edu.campusnetwork/notifications');

class AuthState {
  const AuthState({
    this.user,
    this.booting = true,
    this.guestEntered = false,
  });

  final CNUser? user;
  final bool booting;
  final bool guestEntered;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    CNUser? user,
    bool clearUser = false,
    bool? booting,
    bool? guestEntered,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        booting: booting ?? this.booting,
        guestEntered: guestEntered ?? this.guestEntered,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._api, this._onSyncUniversity) : super(const AuthState()) {
    bootstrap();
  }

  final ApiClient _api;
  final Future<void> Function(String uniCode) _onSyncUniversity;

  Future<void> bootstrap() async {
    try {
      final token = await _api.tokens.getAccess();
      if (token == null || token.isEmpty) {
        state = state.copyWith(booting: false, clearUser: true);
        return;
      }
      final res = await _api.dio.get('/auth/me/');
      final u = CNUser.fromJson(Map<String, dynamic>.from(res.data as Map));
      if (!u.isOgAdmin) {
        await _onSyncUniversity(u.university);
      }
      state = AuthState(user: u, booting: false, guestEntered: true);
    } catch (_) {
      state = state.copyWith(booting: false, clearUser: true);
    }
  }

  void enterAsGuest() {
    state = state.copyWith(guestEntered: true);
  }

  Future<void> login(String username, String password) async {
    final res = await _api.dio.post('/auth/login/', data: {'username': username, 'password': password});
    final data = Map<String, dynamic>.from(res.data as Map);
    await _api.tokens.saveTokens(
      access: data['access'].toString(),
      refresh: data['refresh']?.toString(),
    );
    final u = CNUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    if (!u.isOgAdmin) {
      await _onSyncUniversity(u.university);
    }
    state = AuthState(user: u, booting: false, guestEntered: true);
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final res = await _api.dio.post('/auth/register/', data: {
      'first_name': firstName,
      'last_name': lastName,
      'username': username,
      'email': email,
      'password': password,
      'confirm_password': confirmPassword,
      'university': currentSelectedUniversity,
    });
    final data = Map<String, dynamic>.from(res.data as Map);
    await _api.tokens.saveTokens(
      access: data['access'].toString(),
      refresh: data['refresh']?.toString(),
    );
    final u = CNUser.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    if (!u.isOgAdmin) {
      await _onSyncUniversity(u.university);
    }
    state = AuthState(user: u, booting: false, guestEntered: true);
  }

  void updateUser(CNUser updated) {
    state = state.copyWith(user: updated);
  }

  Future<void> refreshMe() async {
    try {
      final res = await _api.dio.get('/auth/me/');
      final u = CNUser.fromJson(Map<String, dynamic>.from(res.data as Map));
      if (!u.isOgAdmin) {
        await _onSyncUniversity(u.university);
      }
      state = state.copyWith(user: u);
    } catch (_) {}
  }

  Future<void> logout() async {
    await _api.tokens.clear();
    state = const AuthState(booting: false, guestEntered: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(
    ref.watch(apiClientProvider),
    (uniCode) => ref.read(universityProvider.notifier).select(uniCode, markChosen: true),
  ),
);

/// Resilient Faculties / Departments provider:
/// - Calls public GET /api/departments/ WITHOUT stale Authorization header so an expired
///   token or guest launch can never cause a 401.
/// - Retries once automatically on Render cold-start/network hiccup, and exposes
///   `ensureLoaded()` so Feed/SUG/Library/Forms never get permanently stuck showing only "All Faculties".
class DepartmentsNotifier extends StateNotifier<AsyncValue<List<DepartmentItem>>> {
  DepartmentsNotifier(this._uniCode) : super(const AsyncValue.loading()) {
    load();
  }

  final String _uniCode;
  bool _loading = false;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (!force && state.valueOrNull != null && state.valueOrNull!.isNotEmpty) return;
    _loading = true;
    try {
      final publicDio = Dio(
        BaseOptions(
          baseUrl: kApiBase,
          connectTimeout: const Duration(seconds: 35),
          receiveTimeout: const Duration(seconds: 45),
          headers: {
            'Accept': 'application/json',
            'X-University': _uniCode,
          },
        ),
      );
      Response<dynamic> res;
      try {
        res = await publicDio.get('/departments/');
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 2));
        res = await publicDio.get('/departments/');
      }
      final list = res.data is List
          ? res.data as List
          : (res.data is Map ? (res.data['results'] as List? ?? []) : const []);
      final parsed = list
          .whereType<Map>()
          .map((e) => DepartmentItem.fromJson(Map<String, dynamic>.from(e)))
          .where((d) => d.name.trim().isNotEmpty)
          .toList();
      if (mounted) state = AsyncValue.data(parsed);
    } catch (e, st) {
      if (mounted && (state.valueOrNull == null || state.valueOrNull!.isEmpty)) {
        state = AsyncValue.error(e, st);
      }
    } finally {
      _loading = false;
    }
  }

  void ensureLoaded() {
    if (state.valueOrNull == null || state.valueOrNull!.isEmpty) {
      load(force: true);
    }
  }
}

final departmentsProvider = StateNotifierProvider<DepartmentsNotifier, AsyncValue<List<DepartmentItem>>>(
  (ref) {
    final uniCode = ref.watch(universityProvider.select((s) => s.code));
    return DepartmentsNotifier(uniCode);
  },
);

/// Real-Time Notifications Controller (polls automatically every 10s without manual refresh!)
class NotificationsNotifier extends StateNotifier<List<NotificationItem>> {
  NotificationsNotifier(this._api, this._isAuth) : super(const []) {
    if (_isAuth) {
      _requestSystemPermission();
      refresh(initialLoad: true);
      _timer = Timer.periodic(const Duration(seconds: 12), (_) => refresh());
    }
  }

  final ApiClient _api;
  final bool _isAuth;
  Timer? _timer;
  int _lastPushedId = 0;

  int get unreadCount => state.where((n) => !n.read).length;

  Future<void> _requestSystemPermission() async {
    try {
      if (Platform.isAndroid) {
        final st = await Permission.notification.status;
        if (!st.isGranted) {
          await Permission.notification.request();
        }
      }
    } catch (_) {}
  }

  Future<void> _pushToStatusBar(NotificationItem n) async {
    try {
      if (Platform.isAndroid) {
        await _notifChannel.invokeMethod('showNotification', {
          'id': n.id,
          'title': 'CampusNetwork',
          'body': n.text,
        });
      }
    } catch (_) {}
  }

  Future<void> refresh({bool initialLoad = false}) async {
    if (!_isAuth) return;
    try {
      final res = await _api.dio.get('/notifications/');
      final raw = res.data is List ? res.data as List : (res.data['results'] as List? ?? []);
      final parsed = raw.whereType<Map>().map((e) => NotificationItem.fromJson(Map<String, dynamic>.from(e))).toList();
      if (parsed.isNotEmpty) {
        final newestId = parsed.first.id;
        if (initialLoad || _lastPushedId == 0) {
          _lastPushedId = newestId;
        } else if (newestId > _lastPushedId) {
          for (final item in parsed.where((n) => n.id > _lastPushedId && !n.read).take(3)) {
            _pushToStatusBar(item);
          }
          _lastPushedId = newestId;
        }
      }
      state = parsed;
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    state = state.map((n) => n.copyWith(read: true)).toList();
    try {
      await _api.dio.post('/notifications/mark_all_read/');
    } catch (_) {}
  }

  Future<void> clearAll() async {
    state = const [];
    try {
      await _api.dio.delete('/notifications/clear_all/');
    } catch (_) {}
  }

  Future<void> markRead(int id) async {
    state = state.map((n) => n.id == id ? n.copyWith(read: true) : n).toList();
    try {
      await _api.dio.post('/notifications/$id/read/');
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, List<NotificationItem>>((ref) {
  final api = ref.watch(apiClientProvider);
  final isAuth = ref.watch(authProvider.select((s) => s.isAuthenticated));
  return NotificationsNotifier(api, isAuth);
});

final unreadNotificationsCountProvider = Provider<int>(
  (ref) => ref.watch(notificationsProvider).where((n) => !n.read).length,
);
