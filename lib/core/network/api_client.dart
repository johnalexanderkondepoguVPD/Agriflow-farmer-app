import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../services/connectivity_service.dart';

class TokenStore {
  static const _s = FlutterSecureStorage();
  static const _fallbackAccessKey = 'fallback_access_token';
  static const _fallbackRefreshKey = 'fallback_refresh_token';
  static String? _cachedAccess;
  static String? _cachedRefresh;

  Future<String?> get access async {
    if (_cachedAccess != null && _cachedAccess!.isNotEmpty) return _cachedAccess;
    try {
      _cachedAccess = await _s.read(key: 'access_token');
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        _cachedAccess = prefs.getString(_fallbackAccessKey);
      } catch (_) {}
    }
    return _cachedAccess;
  }

  Future<String?> get refresh async {
    if (_cachedRefresh != null && _cachedRefresh!.isNotEmpty) return _cachedRefresh;
    try {
      _cachedRefresh = await _s.read(key: 'refresh_token');
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        _cachedRefresh = prefs.getString(_fallbackRefreshKey);
      } catch (_) {}
    }
    return _cachedRefresh;
  }

  Future<void> save(String access, String refresh) async {
    _cachedAccess = access;
    _cachedRefresh = refresh;
    try {
      await _s.write(key: 'access_token', value: access);
      await _s.write(key: 'refresh_token', value: refresh);
    } catch (_) {
      // Fallback for sideloaded iOS builds where Keychain entitlements (-34018) fail.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_fallbackAccessKey, access);
        await prefs.setString(_fallbackRefreshKey, refresh);
      } catch (_) {}
    }
  }

  Future<void> clear() async {
    _cachedAccess = null;
    _cachedRefresh = null;
    try {
      await _s.deleteAll();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_fallbackAccessKey);
      await prefs.remove(_fallbackRefreshKey);
    } catch (_) {}
  }
}

class ApiException implements Exception {
  ApiException(this.status, this.code, this.message, [this.details]);
  final int status;
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(this._tokens, {this.onSessionExpired}) {
    dio = Dio(BaseOptions(
      baseUrl: AppConstants.apiBaseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ));

    dio.interceptors.add(QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        var token = await _tokens.access;
        // If access token is null/empty and this is not a public auth call, attempt proactive refresh
        if ((token == null || token.isEmpty) && !options.path.startsWith('/auth/')) {
          final refresh = await _tokens.refresh;
          if (refresh != null && refresh.isNotEmpty) {
            final refreshed = await _refreshOnce();
            if (refreshed) {
              token = await _tokens.access;
            }
          }
        }
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final isAuthCall = error.requestOptions.path.startsWith('/auth/');
        if (error.response?.statusCode == 401 &&
            !isAuthCall &&
            error.requestOptions.extra['retried'] != true) {
          if (await _refreshOnce()) {
            final retry = error.requestOptions..extra['retried'] = true;
            retry.headers['Authorization'] = 'Bearer ${await _tokens.access}';
            return handler.resolve(await dio.fetch(retry));
          }
          await _tokens.clear();
          globalSessionExpiredHandler?.call();
          onSessionExpired?.call();
        }
        handler.next(error);
      },
    ));
  }

  static void Function()? globalSessionExpiredHandler;
  static Future<bool>? _staticRefreshing;

  final TokenStore _tokens;
  final void Function()? onSessionExpired;
  late final Dio dio;

  Future<bool> _refreshOnce() =>
      _staticRefreshing ??= _doRefresh().whenComplete(() => _staticRefreshing = null);

  Future<bool> _doRefresh() async {
    final refresh = await _tokens.refresh;
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final res = await Dio(BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      )).post('/auth/refresh', data: {'refresh_token': refresh});
      final data = res.data['data'];
      if (data is Map && data['access_token'] != null) {
        await _tokens.save(data['access_token'].toString(), data['refresh_token']?.toString() ?? refresh);
        return true;
      }
      return false;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<T> call<T>(
    Future<Response> Function(Dio d) request,
    T Function(dynamic data) parse,
  ) async {
    try {
      final res = await request(dio);
      return parse(res.data['data']);
    } on DioException catch (e) {
      throw _parseDioException(e);
    }
  }

  Future<Page<T>> page<T>(
    Future<Response> Function(Dio d) request,
    T Function(Map<String, dynamic>) item,
  ) async {
    try {
      final res = await request(dio);
      final p = res.data['pagination'] as Map<String, dynamic>? ?? {};
      return Page(
        (res.data['data'] as List)
            .map((e) => item(Map<String, dynamic>.from(e as Map)))
            .toList(),
        page: (p['page'] as num?)?.toInt() ?? 1,
        total: (p['total'] as num?)?.toInt() ?? 0,
        totalPages: (p['total_pages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      throw _parseDioException(e);
    }
  }

  ApiException _parseDioException(DioException e) {
    final status = e.response?.statusCode ?? 0;
    final body = e.response?.data;

    if (body is Map) {
      if (body['error'] is Map) {
        final err = body['error'];
        String msg = err['message']?.toString() ?? '';

        // If message is generic validation error, extract human-friendly field details
        if (msg == 'Request validation failed' ||
            msg.isEmpty ||
            err['code'] == 'VALIDATION_ERROR') {
          final details = err['details'];
          if (details is Map && details['errors'] is List && (details['errors'] as List).isNotEmpty) {
            final first = (details['errors'] as List).first;
            if (first is Map) {
              final loc = first['loc'] as List?;
              final field = loc != null && loc.isNotEmpty ? loc.last.toString() : '';
              final errType = first['type']?.toString() ?? '';
              final rawMsg = first['msg']?.toString() ?? '';

              if (field == 'delivery_address') {
                msg = 'Origin farm / village address is required.';
              } else if (field == 'quantity_kg') {
                msg = 'Please enter a valid quantity in kg.';
              } else if (field == 'warehouse_id') {
                msg = 'Warehouse location is required.';
              } else if (field == 'bank_name') {
                msg = 'Bank name is required.';
              } else if (field == 'account_number') {
                msg = 'Account number is required.';
              } else if (field == 'ifsc_code') {
                msg = 'Please enter a valid IFSC code.';
              } else if (field == 'crop_type') {
                msg = 'Crop type is required.';
              } else if (field == 'acres') {
                msg = 'Please enter valid acres.';
              } else if (field == 'sowing_date') {
                msg = 'Sowing date is required.';
              } else if (field == 'farmer_comment' || field == 'reason') {
                msg = 'Reason is required (minimum 3 characters).';
              } else if (errType.contains('missing') || errType.contains('string_too_short')) {
                final readable = field.replaceAll('_', ' ');
                msg = readable.isNotEmpty
                    ? '${readable[0].toUpperCase()}${readable.substring(1)} is required.'
                    : 'A required field is missing.';
              } else if (rawMsg.isNotEmpty) {
                msg = rawMsg.replaceFirst(RegExp(r'^Value error,\s*'), '');
              }
            }
          }
        }

        if (msg.isEmpty || msg == 'Request validation failed') {
          msg = _fallbackStatusMessage(status);
        }

        if (status == 401 ||
            err['code'] == 'UNAUTHORIZED' ||
            msg.toLowerCase().contains('bearer token') ||
            msg.toLowerCase().contains('token expired') ||
            msg.toLowerCase().contains('not authenticated') ||
            msg.toLowerCase().contains('session expired') ||
            msg.toLowerCase().contains('invalid token')) {
          msg = 'Your session has expired. Please log in again.';
        }

        return ApiException(
          status,
          err['code']?.toString() ?? 'ERROR',
          msg,
          (err['details'] as Map?)?.cast<String, dynamic>(),
        );
      } else if (body['detail'] != null) {
        final detail = body['detail'];
        String msg = '';
        if (detail is String) {
          msg = detail;
        } else if (detail is List && detail.isNotEmpty) {
          final first = detail.first;
          if (first is Map && first['msg'] != null) {
            msg = first['msg'].toString().replaceFirst(RegExp(r'^Value error,\s*'), '');
          }
        }
        if (msg.isEmpty) msg = _fallbackStatusMessage(status);
        if (status == 401 ||
            msg.toLowerCase().contains('bearer token') ||
            msg.toLowerCase().contains('token expired') ||
            msg.toLowerCase().contains('not authenticated') ||
            msg.toLowerCase().contains('session expired') ||
            msg.toLowerCase().contains('invalid token')) {
          msg = 'Your session has expired. Please log in again.';
        }
        return ApiException(status, 'API_ERROR', msg);
      } else if (body['message'] != null) {
        String msg = body['message'].toString();
        if (status == 401 ||
            msg.toLowerCase().contains('bearer token') ||
            msg.toLowerCase().contains('token expired') ||
            msg.toLowerCase().contains('not authenticated') ||
            msg.toLowerCase().contains('session expired') ||
            msg.toLowerCase().contains('invalid token')) {
          msg = 'Your session has expired. Please log in again.';
        }
        return ApiException(status, 'API_ERROR', msg);
      }
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      ConnectivityService().markOffline();
      return ApiException(status, 'TIMEOUT', 'Connection timed out. Please check your internet connection.');
    }

    ConnectivityService().markOffline();
    return ApiException(status, 'NETWORK', _fallbackStatusMessage(status));
  }

  String _fallbackStatusMessage(int status) {
    switch (status) {
      case 400:
        return 'Invalid request. Please check entered information.';
      case 401:
        return 'Your session has expired. Please log in again.';
      case 403:
        return 'Access denied. You do not have permission for this action.';
      case 404:
        return 'Requested information was not found.';
      case 409:
        return 'A conflicting record already exists.';
      case 422:
        return 'Please verify all required fields and try again.';
      case 429:
        return 'Too many requests. Please wait a moment and try again.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'Server is temporarily unavailable. Please try again shortly.';
      default:
        return 'Network connection issue. Please check your internet connection.';
    }
  }
}

class Page<T> {
  Page(this.items, {required this.page, required this.total, required this.totalPages});
  final List<T> items;
  final int page, total, totalPages;
  bool get hasMore => page < totalPages;
}
