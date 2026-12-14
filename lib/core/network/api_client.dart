import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';
import 'api_exceptions.dart';

/// Parsed envelope returned by every CryptoPulse backend endpoint.
class ApiResponse<T> {
  final T data;
  final String dataSource;
  final bool cached;
  final String? upstreamSource;
  final bool isMock;
  final String? warning;
  final DateTime? timestamp;

  const ApiResponse({
    required this.data,
    required this.dataSource,
    this.cached = false,
    this.upstreamSource,
    this.isMock = false,
    this.warning,
    this.timestamp,
  });

  String get sourceLabel {
    if (isMock || dataSource == 'mock_fallback') {
      return 'Mock Fallback';
    }
    if (cached || dataSource == 'cache') {
      final origin = upstreamSource != null ? ' (${_formatProvider(upstreamSource!)})' : '';
      return 'Cached$origin';
    }
    return _formatProvider(dataSource);
  }

  static String _formatProvider(String raw) {
    switch (raw.toLowerCase()) {
      case 'coingecko':
        return 'CoinGecko';
      case 'binance':
        return 'Binance';
      case 'cache':
        return 'Cached';
      case 'mock_fallback':
        return 'Mock Fallback';
      default:
        return raw;
    }
  }
}

class ApiClient {
  final Dio _dio;
  final bool _autoResolveHost;
  Future<void>? _resolveFuture;
  bool _hostResolved = false;

  ApiClient({Dio? dio})
      : _autoResolveHost = dio == null,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConstants.baseUrl,
                connectTimeout: ApiConstants.connectTimeout,
                receiveTimeout: ApiConstants.receiveTimeout,
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    if (kDebugMode && dio == null) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          requestHeader: false,
          responseHeader: false,
          logPrint: (obj) => debugPrint('[API] $obj'),
        ),
      );
    }
  }

  String get currentBaseUrl => _dio.options.baseUrl;

  Future<void> setCustomBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) {
      await prefs.remove(ApiConstants.customBaseUrlStorageKey);
      _dio.options.baseUrl = ApiConstants.baseUrl;
      _hostResolved = false;
      _resolveFuture = null;
      return;
    }

    final normalized = trimmed.replaceAll(RegExp(r'/+$'), '');
    await prefs.setString(ApiConstants.customBaseUrlStorageKey, normalized);
    _dio.options.baseUrl = normalized;
    _hostResolved = true;
  }

  Future<void> _ensureResolvedBaseUrl() {
    if (!_autoResolveHost || _hostResolved) {
      return Future<void>.value();
    }
    return _resolveFuture ??= _resolveBaseUrlOnce();
  }

  Future<void> _resolveBaseUrlOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(ApiConstants.customBaseUrlStorageKey)?.trim();
      if (savedUrl != null && savedUrl.isNotEmpty) {
        _dio.options.baseUrl = savedUrl;
        _hostResolved = true;
        return;
      }

      // If no explicit --dart-define=API_BASE_URL was supplied, check if local adb-reversed
      // loopback (127.0.0.1:5000) is reachable before falling back to emulator 10.0.2.2:5000.
      if (!ApiConstants.hasCustomBaseUrl &&
          _dio.options.baseUrl == 'http://10.0.2.2:5000') {
        final probeDio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.loopbackUrl,
            connectTimeout: const Duration(milliseconds: 1200),
            receiveTimeout: const Duration(milliseconds: 1200),
          ),
        );
        try {
          final res = await probeDio.get<dynamic>(ApiConstants.health);
          if (res.statusCode == 200) {
            _dio.options.baseUrl = ApiConstants.loopbackUrl;
            if (kDebugMode) {
              debugPrint('[API] Resolved backend via loopback: ${ApiConstants.loopbackUrl}');
            }
          }
        } catch (_) {
          // Loopback not forwarded; keep default 10.0.2.2:5000 for Android emulator.
        } finally {
          probeDio.close();
        }
      }
    } catch (_) {
      // Ignore SharedPreferences errors in non-initialized environments.
    } finally {
      _hostResolved = true;
    }
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) parser,
    CancelToken? cancelToken,
  }) async {
    await _ensureResolvedBaseUrl();

    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Unexpected response format from backend server.',
          code: 'INVALID_RESPONSE',
        );
      }

      if (body['success'] != true) {
        throw _parseBackendError(body, response.statusCode);
      }

      final meta = body['meta'] is Map<String, dynamic>
          ? body['meta'] as Map<String, dynamic>
          : const <String, dynamic>{};

      final timestampRaw = meta['timestamp'] as String?;

      return ApiResponse<T>(
        data: parser(body['data']),
        dataSource: (body['dataSource'] as String?) ?? 'unknown',
        cached: (meta['cached'] as bool?) ?? false,
        upstreamSource: meta['upstreamSource'] as String?,
        isMock: (meta['isMock'] as bool?) ?? false,
        warning: meta['warning'] as String?,
        timestamp: timestampRaw != null ? DateTime.tryParse(timestampRaw) : null,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  ApiException _parseBackendError(Map<String, dynamic> body, int? statusCode) {
    final errorObj = body['error'] is Map<String, dynamic>
        ? body['error'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final code = (errorObj['code'] as String?) ?? 'API_ERROR';
    final status = (errorObj['statusCode'] as int?) ?? statusCode;
    final message = (errorObj['message'] as String?) ?? 'Request failed.';
    final dataSource = body['dataSource'] as String?;

    if (status == 429 || code == 'EXTERNAL_RATE_LIMIT' || code == 'RATE_LIMIT_EXCEEDED') {
      return RateLimitException(message, dataSource);
    }
    if (status == 404) {
      return NotFoundException(message, dataSource);
    }
    if (status == 400) {
      return ValidationException(message);
    }
    if (status == 503) {
      return ServerUnavailableException(message, dataSource);
    }
    return ApiException(
      message: message,
      statusCode: status,
      code: code,
      dataSource: dataSource,
    );
  }

  ApiException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.cancel) {
      return const RequestCancelledException();
    }

    if (e.response?.data is Map<String, dynamic>) {
      return _parseBackendError(
        e.response!.data as Map<String, dynamic>,
        e.response?.statusCode,
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ServerUnavailableException(
        'Connection timed out reaching ${_dio.options.baseUrl}. '
        'For physical devices on Wi-Fi, pass --dart-define=API_BASE_URL=http://<PC_LAN_IP>:5000 or run "adb reverse tcp:5000 tcp:5000".',
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return const NetworkException();
    }

    return ApiException(
      message: e.message ?? 'Unexpected network error occurred.',
      statusCode: e.response?.statusCode,
    );
  }
}
