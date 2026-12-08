import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredTokens {
  const StoredTokens({this.accessToken, this.refreshToken});

  final String? accessToken;
  final String? refreshToken;

  bool get hasTokens =>
      accessToken != null && accessToken!.isNotEmpty;
}

abstract class TokenStorage {
  Future<StoredTokens> readTokens();
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  });
  Future<void> clearTokens();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'huedimo_access_token';
  static const _refreshKey = 'huedimo_refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredTokens> readTokens() async {
    try {
      final access = await _storage.read(key: _accessKey);
      final refresh = await _storage.read(key: _refreshKey);
      return StoredTokens(accessToken: access, refreshToken: refresh);
    } catch (_) {
      return const StoredTokens();
    }
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _refreshKey, value: refreshToken);
    }
  }

  @override
  Future<void> clearTokens() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

class InMemoryTokenStorage implements TokenStorage {
  StoredTokens _tokens = const StoredTokens();

  @override
  Future<StoredTokens> readTokens() async => _tokens;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    _tokens = StoredTokens(
      accessToken: accessToken,
      refreshToken: refreshToken ?? _tokens.refreshToken,
    );
  }

  @override
  Future<void> clearTokens() async {
    _tokens = const StoredTokens();
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);
