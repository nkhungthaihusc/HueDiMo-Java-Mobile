import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;

  static ApiException fromDio(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      final serverMessage = _extractMessage(data);
      if (serverMessage != null) {
        return ApiException(serverMessage, statusCode: status);
      }
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => const ApiException(
            'Kết nối tới máy chủ bị quá thời gian. Vui lòng thử lại.',
            isNetworkError: true,
          ),
        DioExceptionType.connectionError => const ApiException(
            'Không thể kết nối tới backend Spring Boot. Kiểm tra mạng hoặc API_BASE_URL.',
            isNetworkError: true,
          ),
        _ => ApiException(
            status != null
                ? 'Yêu cầu thất bại (mã $status).'
                : 'Đã có lỗi xảy ra. Vui lòng thử lại.',
            statusCode: status,
          ),
      };
    }
    if (error is FormatException) {
      return ApiException(error.message);
    }
    return ApiException(error.toString());
  }

  static String? _extractMessage(Object? data) {
    if (data is Map<String, dynamic>) {
      final msg = data['message'];
      if (msg is String && msg.trim().isNotEmpty) {
        return msg.trim();
      }
      final err = data['error'];
      if (err is Map<String, dynamic> && err['message'] is String) {
        return (err['message'] as String).trim();
      }
      if (data['data'] is Map<String, dynamic>) {
        final fieldErrors = (data['data'] as Map<String, dynamic>).values
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (fieldErrors.isNotEmpty) {
          return fieldErrors.join('\n');
        }
      }
    }
    return null;
  }
}
