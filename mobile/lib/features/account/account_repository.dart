import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import 'account_models.dart';

class AccountRepository {
  AccountRepository(this._dio);

  final Dio _dio;

  Future<AuthSessionResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AuthSessionResult.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> sendOtp(String email) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/send-otp',
        data: {'email': email.trim()},
      );
      unwrapSpringData<Object?>(response);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/verify-otp',
        data: {'email': email.trim(), 'otp': otp.trim()},
      );
      unwrapSpringData<Object?>(response);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AuthSessionResult> register({
    required String email,
    required String password,
    required String name,
    String? otp,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/auth/register',
        data: {
          'email': email.trim(),
          'password': password,
          'name': name.trim(),
          if (otp != null && otp.trim().isNotEmpty) 'otp': otp.trim(),
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AuthSessionResult.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AuthUser> getMe() async {
    try {
      final response = await _dio.get<Object?>('/api/auth/me');
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AuthUser.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<AuthUser> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        '/api/auth/profile',
        data: {
          if (name != null) 'name': name.trim(),
          if (avatarUrl != null) 'avatarUrl': avatarUrl.trim(),
        },
      );
      final data = unwrapSpringData<Map<String, dynamic>>(response);
      return AuthUser.fromJson(data);
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post<Object?>('/api/auth/logout');
    } catch (_) {
      // Logout on client still clears local tokens even if network fails.
    }
  }

  Future<List<LeaderboardUser>> getLeaderboard({int limit = 20}) async {
    try {
      final response = await _dio.get<Object?>(
        '/api/leaderboard',
        queryParameters: {'limit': limit},
      );
      final list = unwrapSpringData<List<dynamic>>(response);
      return [
        for (final row in list)
          if (row is Map<String, dynamic>) LeaderboardUser.fromJson(row),
      ];
    } catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(dioProvider)),
);

final leaderboardProvider = FutureProvider<List<LeaderboardUser>>((ref) {
  return ref.watch(accountRepositoryProvider).getLeaderboard(limit: 20);
});
