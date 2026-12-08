import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 25),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  Completer<String?>? refreshCompleter;

  Future<String?> refreshAccessToken() async {
    if (refreshCompleter != null) {
      return refreshCompleter!.future;
    }
    final completer = Completer<String?>();
    refreshCompleter = completer;
    try {
      final tokens = await storage.readTokens();
      final refresh = tokens.refreshToken;
      if (refresh == null || refresh.isEmpty) {
        completer.complete(null);
        return null;
      }
      final plainDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
      try {
        final response = await plainDio.post<Map<String, dynamic>>(
          '/api/auth/refresh',
          data: {'refreshToken': refresh},
        );
        final payload = response.data?['data'];
        if (payload is Map<String, dynamic> &&
            payload['accessToken'] is String) {
          final newAccess = payload['accessToken'] as String;
          final newRefresh = payload['refreshToken'] as String?;
          await storage.saveTokens(
            accessToken: newAccess,
            refreshToken: newRefresh,
          );
          completer.complete(newAccess);
          return newAccess;
        }
        await storage.clearTokens();
        completer.complete(null);
        return null;
      } finally {
        plainDio.close();
      }
    } catch (_) {
      await storage.clearTokens();
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      return null;
    } finally {
      refreshCompleter = null;
    }
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final tokens = await storage.readTokens();
        final access = tokens.accessToken;
        if (access != null &&
            access.isNotEmpty &&
            !options.headers.containsKey('Authorization')) {
          options.headers['Authorization'] = 'Bearer $access';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final status = error.response?.statusCode;
        final request = error.requestOptions;
        final isAuthPath = request.path.startsWith('/api/auth/login') ||
            request.path.startsWith('/api/auth/register') ||
            request.path.startsWith('/api/auth/refresh');
        final alreadyRetried = request.extra['retried'] == true;
        final isIdempotentRead = request.method.toUpperCase() == 'GET';

        if (status == 401 &&
            !isAuthPath &&
            !alreadyRetried &&
            isIdempotentRead) {
          final newToken = await refreshAccessToken();
          if (newToken != null && newToken.isNotEmpty) {
            request.extra['retried'] = true;
            request.headers['Authorization'] = 'Bearer $newToken';
            try {
              final retriedResponse = await dio.fetch<Object?>(request);
              return handler.resolve(retriedResponse);
            } catch (retryError) {
              if (retryError is DioException) {
                return handler.next(retryError);
              }
            }
          }
        }
        handler.next(error);
      },
    ),
  );

  ref.onDispose(() => dio.close(force: true));
  return dio;
});

T unwrapSpringData<T>(Response<Object?> response) {
  final body = response.data;
  if (body is! Map<String, dynamic>) {
    throw const FormatException('Phản hồi từ máy chủ không đúng định dạng.');
  }
  if (body['success'] == false) {
    final msg = body['message'] is String
        ? (body['message'] as String)
        : 'Yêu cầu không thành công.';
    throw ApiException(msg, statusCode: response.statusCode);
  }
  return body['data'] as T;
}

String unwrapSpringMessage(Response<Object?> response) {
  final body = response.data;
  if (body is Map<String, dynamic> && body['message'] is String) {
    return body['message'] as String;
  }
  return 'Thành công';
}
