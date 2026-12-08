import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/storage/token_storage.dart';
import 'account_models.dart';
import 'account_repository.dart';

class AuthNotifier extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    final storage = ref.read(tokenStorageProvider);
    final tokens = await storage.readTokens();
    if (!tokens.hasTokens) {
      return null;
    }
    try {
      return await ref.read(accountRepositoryProvider).getMe();
    } on ApiException catch (error) {
      if (error.isUnauthorized || error.statusCode == 403) {
        await storage.clearTokens();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final session = await ref
        .read(accountRepositoryProvider)
        .login(email: email, password: password);
    await ref.read(tokenStorageProvider).saveTokens(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
        );
    try {
      final fullUser = await ref.read(accountRepositoryProvider).getMe();
      state = AsyncData(fullUser);
      return fullUser;
    } catch (_) {
      state = AsyncData(session.user);
      return session.user;
    }
  }

  Future<AuthUser> register({
    required String email,
    required String password,
    required String name,
    String? otp,
  }) async {
    final session = await ref.read(accountRepositoryProvider).register(
          email: email,
          password: password,
          name: name,
          otp: otp,
        );
    await ref.read(tokenStorageProvider).saveTokens(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
        );
    state = AsyncData(session.user);
    return session.user;
  }

  Future<void> refreshProfile() async {
    final tokens = await ref.read(tokenStorageProvider).readTokens();
    if (!tokens.hasTokens) {
      state = const AsyncData(null);
      return;
    }
    try {
      final user = await ref.read(accountRepositoryProvider).getMe();
      state = AsyncData(user);
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await ref.read(tokenStorageProvider).clearTokens();
        state = const AsyncData(null);
      }
    }
  }

  Future<AuthUser> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    final updated = await ref
        .read(accountRepositoryProvider)
        .updateProfile(name: name, avatarUrl: avatarUrl);
    state = AsyncData(updated);
    return updated;
  }

  void updateGamification({int? points, int? checkinCount}) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(points: points, checkinCount: checkinCount),
    );
  }

  Future<void> logout() async {
    await ref.read(accountRepositoryProvider).logout();
    await ref.read(tokenStorageProvider).clearTokens();
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthUser?>(
  AuthNotifier.new,
);
