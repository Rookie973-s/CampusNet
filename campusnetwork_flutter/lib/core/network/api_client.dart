import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../university/university_provider.dart';

const String kApiBase = 'https://api.campusnetwork.com.ng/api';
const String kWebOrigin = 'https://campusnetwork.com.ng';

const _kAccessKey = 'cn_access';
const _kRefreshKey = 'cn_refresh';

const String kApiOrigin = 'https://api.campusnetwork.com.ng';

/// Ensures any media URL (absolute http:// or relative /media/...) always
/// resolves to a valid HTTPS URL so Android, iOS & Web display synced media identically.
String? normalizeMediaUrl(String? url) {
  if (url == null || url.trim().isEmpty) return null;
  final u = url.trim();
  if (u.startsWith('/')) {
    return '$kApiOrigin$u';
  }
  if (u.startsWith('http://') && (u.contains('onrender.com') || u.contains('campusnetwork.com.ng'))) {
    return 'https://${u.substring(7)}';
  }
  return u;
}

/// Clean human-readable error extraction — NEVER exposes backend hostnames, URLs,
/// DioException internals, SocketException, or raw HTML error pages to users.
String _sanitizeMsg(String raw, String fallback) {
  final t = raw.trim();
  if (t.isEmpty) return fallback;
  final lower = t.toLowerCase();
  if (lower.contains('failed host lookup') ||
      lower.contains('socketexception') ||
      lower.contains('connection errored') ||
      lower.contains('network is unreachable') ||
      lower.contains('connection refused') ||
      lower.contains('connection reset')) {
    return 'No internet connection. Please check your network and try again.';
  }
  if (lower.contains('timed out') || lower.contains('timeout')) {
    return 'The connection timed out. Please try again.';
  }
  if (lower.contains('onrender.com') ||
      lower.contains('campusnetwork.com.ng') ||
      lower.contains('http://') ||
      lower.contains('https://') ||
      lower.contains('dioexception') ||
      lower.contains('requestoptions') ||
      lower.contains('validatestatus') ||
      lower.contains('<!doctype') ||
      lower.contains('<html')) {
    return fallback;
  }
  return t.length > 180 ? '${t.substring(0, 177)}...' : t;
}

/// Structured API error for field-level validation & distinct login messages (§14.2).
class ParsedApiError {
  const ParsedApiError({required this.message, this.code, this.field});
  final String message;
  final String? code;
  final String? field;
}

ParsedApiError parseDetailedApiError(Object err, [String fallback = 'Something went wrong. Please try again.']) {
  if (err is DioException) {
    switch (err.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        if (err.response == null) {
          return const ParsedApiError(
            message: 'No internet connection. Please check your network and try again.',
            code: 'network_error',
            field: 'non_field',
          );
        }
        break;
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ParsedApiError(
          message: 'The server took too long to respond. Please check your connection and try again.',
          code: 'timeout',
          field: 'non_field',
        );
      case DioExceptionType.cancel:
        return const ParsedApiError(message: 'Upload cancelled.', code: 'cancelled', field: 'non_field');
      case DioExceptionType.badCertificate:
        return const ParsedApiError(
          message: 'Secure connection could not be verified. Please check your device date/time and network.',
          code: 'network_error',
          field: 'non_field',
        );
      case DioExceptionType.badResponse:
      default:
        break;
    }

    final statusCode = err.response?.statusCode ?? 0;
    if (statusCode >= 500) {
      return const ParsedApiError(
        message: 'Something went wrong on our end. Please try again in a moment.',
        code: 'server_error',
        field: 'non_field',
      );
    }

    final data = err.response?.data;
    if (data is Map) {
      final code = data['code']?.toString();
      final field = data['field']?.toString();
      if (data['detail'] is String) {
        return ParsedApiError(
          message: _sanitizeMsg(data['detail'] as String, fallback),
          code: code,
          field: field,
        );
      }
      if (data.isNotEmpty) {
        final key = data.keys.firstWhere(
          (k) => k != 'code' && k != 'field',
          orElse: () => data.keys.first,
        );
        final val = data[key];
        final msg = val is List && val.isNotEmpty ? val.first.toString() : val.toString();
        final combined = key == 'non_field_errors' ? msg : '$key: $msg';
        return ParsedApiError(
          message: _sanitizeMsg(combined, fallback),
          code: code,
          field: field ?? key.toString(),
        );
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return ParsedApiError(message: _sanitizeMsg(data, fallback));
    }

    if (statusCode == 401) {
      return const ParsedApiError(
        message: 'Please sign in to continue.',
        code: 'unauthorized',
        field: 'non_field',
      );
    }
    return ParsedApiError(message: fallback);
  }
  final raw = err.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  return ParsedApiError(message: _sanitizeMsg(raw, fallback));
}

String parseApiError(Object err, [String fallback = 'Something went wrong. Please try again.']) {
  return parseDetailedApiError(err, fallback).message;
}

class TokenStorage {
  const TokenStorage(this._storage);
  final FlutterSecureStorage _storage;

  Future<String?> getAccess() => _storage.read(key: _kAccessKey);
  Future<String?> getRefresh() => _storage.read(key: _kRefreshKey);

  Future<void> saveTokens({required String access, String? refresh}) async {
    await _storage.write(key: _kAccessKey, value: access);
    if (refresh != null && refresh.isNotEmpty) {
      await _storage.write(key: _kRefreshKey, value: refresh);
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: _kAccessKey);
    await _storage.delete(key: _kRefreshKey);
  }
}

class ApiClient {
  ApiClient(this.tokens) {
    dio = Dio(
      BaseOptions(
        baseUrl: kApiBase,
        connectTimeout: const Duration(seconds: 35),
        receiveTimeout: const Duration(seconds: 45),
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['X-University'] = currentSelectedUniversity;
          final path = options.path;
          final isPublicAuth = path.contains('/auth/login') ||
              path.contains('/auth/register') ||
              path.contains('/auth/google') ||
              path.contains('/auth/refresh') ||
              path.contains('/auth/forgot-password') ||
              path.contains('/auth/verify-reset') ||
              path.contains('/auth/reset-password') ||
              path.contains('/auth/verify-email');
          if (!isPublicAuth) {
            final access = await tokens.getAccess();
            if (access != null && access.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $access';
            }
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final path = error.requestOptions.path;
          final isAuthEndpoint = path.contains('/auth/login') || path.contains('/auth/register');
          if (!isAuthEndpoint &&
              error.response?.statusCode == 401 &&
              error.requestOptions.extra['_retried'] != true) {
            final refreshed = await _tryRefresh();
            if (refreshed) {
              final opts = error.requestOptions;
              opts.extra['_retried'] = true;
              final newAccess = await tokens.getAccess();
              opts.headers['Authorization'] = 'Bearer $newAccess';
              try {
                final retryRes = await dio.fetch(opts);
                return handler.resolve(retryRes);
              } catch (_) {}
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  late final Dio dio;
  final TokenStorage tokens;
  Future<bool>? _refreshInFlight;

  Future<bool> _tryRefresh() {
    _refreshInFlight ??= () async {
      try {
        final refresh = await tokens.getRefresh();
        if (refresh == null || refresh.isEmpty) return false;
        final res = await Dio(BaseOptions(baseUrl: kApiBase)).post(
          '/auth/refresh/',
          data: {'refresh': refresh},
        );
        final access = res.data['access']?.toString();
        final nextRefresh = res.data['refresh']?.toString() ?? refresh;
        if (access != null && access.isNotEmpty) {
          await tokens.saveTokens(access: access, refresh: nextRefresh);
          return true;
        }
        await tokens.clear();
        return false;
      } catch (_) {
        await tokens.clear();
        return false;
      } finally {
        _refreshInFlight = null;
      }
    }();
    return _refreshInFlight!;
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (_) => const TokenStorage(FlutterSecureStorage()),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(tokenStorageProvider)),
);
