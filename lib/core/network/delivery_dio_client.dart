import 'dart:async';

import 'package:dio/dio.dart';

import '../constants/delivery_api_constants.dart';
import '../services/delivery_storage_service.dart';

/// Normalized API / transport exception thrown by [DeliveryDioClient].
class DeliveryApiException implements Exception {
  const DeliveryApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.details,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final dynamic details;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isNetworkError => statusCode == null;

  @override
  String toString() =>
      'DeliveryApiException(statusCode: $statusCode, code: $code, message: $message)';
}

/// Authenticated HTTP client for the ModaRappid Delivery Partner app.
///
/// Injects `Authorization: Bearer <token>` on protected requests and
/// performs single-flight token refresh on `401` before retrying.
class DeliveryDioClient {
  DeliveryDioClient({
    required DeliveryStorageService storageService,
    String? baseUrl,
    Dio? dio,
    Dio? refreshDio,
    this.onSessionExpired,
  })  : _storage = storageService,
        _baseUrl = baseUrl ?? DeliveryApiConstants.defaultBaseUrl,
        _dio = dio ??
            Dio(_buildOptions(baseUrl ?? DeliveryApiConstants.defaultBaseUrl)),
        _refreshDio = refreshDio ??
            Dio(_buildOptions(baseUrl ?? DeliveryApiConstants.defaultBaseUrl)) {
    _attachInterceptors();
  }

  final DeliveryStorageService _storage;
  final String _baseUrl;
  final Dio _dio;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;

  Completer<String?>? _refreshCompleter;

  Dio get rawDio => _dio;
  String get baseUrl => _baseUrl;

  static BaseOptions _buildOptions(String baseUrl) => BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: DeliveryApiConstants.connectTimeout,
        receiveTimeout: DeliveryApiConstants.receiveTimeout,
        sendTimeout: DeliveryApiConstants.sendTimeout,
        headers: const <String, dynamic>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'X-Client-Platform': 'Flutter-Delivery',
        },
      );

  static const Set<String> _publicAuthPaths = <String>{
    DeliveryApiConstants.requestOtp,
    DeliveryApiConstants.verifyOtp,
    DeliveryApiConstants.refreshToken,
  };

  static bool _isPublicAuthPath(String path) =>
      _publicAuthPaths.any((p) => path.endsWith(p));

  void _attachInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
            options.contentType = null;
          }
          final skipAuth = options.extra['skipAuth'] == true ||
              _isPublicAuthPath(options.path);
          if (!skipAuth && !options.headers.containsKey('Authorization')) {
            final token = await _storage.getAccessToken();
            if (token != null && token.trim().isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final status = err.response?.statusCode;
          final requestOptions = err.requestOptions;
          final alreadyRetried = requestOptions.extra['retriedAuth'] == true;
          final skipAuth = requestOptions.extra['skipAuth'] == true ||
              _isPublicAuthPath(requestOptions.path);

          if (status == 401 && !alreadyRetried && !skipAuth) {
            final newToken = await _refreshAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              requestOptions.extra['retriedAuth'] = true;
              requestOptions.headers['Authorization'] = 'Bearer $newToken';
              try {
                final retryResponse = await _dio.fetch<dynamic>(requestOptions);
                handler.resolve(retryResponse);
                return;
              } on DioException catch (retryErr) {
                handler.next(retryErr);
                return;
              }
            }
            onSessionExpired?.call();
          }
          handler.next(err);
        },
      ),
    );
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.trim().isEmpty) {
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<dynamic>(
        DeliveryApiConstants.refreshToken,
        data: <String, dynamic>{'refreshToken': refreshToken},
      );
      final body = response.data;
      if (body is Map<String, dynamic>) {
        final payload = body['data'] is Map<String, dynamic>
            ? body['data'] as Map<String, dynamic>
            : body;
        final newAccess = payload['accessToken']?.toString();
        final newRefresh =
            payload['refreshToken']?.toString() ?? refreshToken;
        if (newAccess != null && newAccess.isNotEmpty) {
          await _storage.saveTokens(
            accessToken: newAccess,
            refreshToken: newRefresh,
          );
          completer.complete(newAccess);
          return newAccess;
        }
      }
      completer.complete(null);
      return null;
    } catch (_) {
      await _storage.clearSession();
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> uploadFile<T>(
    String path, {
    required List<int> bytes,
    required String fileName,
    String folder = 'kyc',
    String fieldName = 'file',
  }) async {
    try {
      final formData = FormData.fromMap(<String, dynamic>{
        'folder': folder,
        fieldName: MultipartFile.fromBytes(bytes, filename: fileName),
      });
      return await _dio.post<T>(path, data: formData);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  DeliveryApiException _mapError(DioException err) {
    final status = err.response?.statusCode;
    final data = err.response?.data;
    String message = err.message ?? 'Network request failed';
    String? code;

    if (data is Map<String, dynamic>) {
      final nestedError = data['error'];
      if (nestedError is Map<String, dynamic>) {
        message = nestedError['message']?.toString() ?? message;
        code = nestedError['code']?.toString();
      } else {
        message = data['message']?.toString() ??
            nestedError?.toString() ??
            message;
        code = data['code']?.toString();
      }
    }

    return DeliveryApiException(
      message: message,
      statusCode: status,
      code: code,
      details: data,
    );
  }
}
