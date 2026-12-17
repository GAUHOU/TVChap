import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api/api_client.dart';

class AuthState {
  AuthState._();

  static final AuthState instance = AuthState._();
  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'tvchap.access_token';
  static const _refreshKey = 'tvchap.refresh_token';

  String? accessToken;
  String? refreshToken;
  Map<String, dynamic>? currentUser;

  Future<bool> storeTokens(
    Map<String, dynamic> response, {
    bool rememberMe = true,
  }) async {
    accessToken = response['access_token'] as String?;
    refreshToken = response['refresh_token'] as String?;
    currentUser = response['user'] is Map
        ? Map<String, dynamic>.from(response['user'] as Map)
        : currentUser;

    if (!rememberMe) {
      try {
        await _storage.delete(key: _accessKey);
        await _storage.delete(key: _refreshKey);
      } on Object {
        // Keep this login usable even if secure storage is unavailable.
      }
      return true;
    }
    try {
      if (refreshToken != null) {
        await _storage.write(key: _refreshKey, value: refreshToken);
      }
      if (accessToken != null) {
        await _storage.write(key: _accessKey, value: accessToken);
      }
      return accessToken != null && refreshToken != null;
    } on Object {
      return false;
    }
  }

  Future<bool> restoreSession() async {
    try {
      accessToken = await _storage.read(key: _accessKey);
      refreshToken = await _storage.read(key: _refreshKey);
    } on Object {
      return false;
    }
    if (refreshToken == null || refreshToken!.isEmpty) {
      return accessToken != null && accessToken!.isNotEmpty;
    }

    final api = ApiClient();
    try {
      final response =
          await api.post(
                'auth/refresh',
                body: {'refresh_token': refreshToken},
                bearerToken: accessToken,
              )
              as Map<String, dynamic>;
      final saved = await storeTokens(response);
      return saved && accessToken != null;
    } on ApiException catch (error) {
      // Only an explicit invalid/expired refresh response ends the session.
      // Network errors and server errors must not erase a locally stored login.
      if (error.statusCode == 401) {
        await clearTokens();
        return false;
      }
      return accessToken != null && accessToken!.isNotEmpty;
    } on Object {
      if (accessToken != null) return true;
      await clearTokens();
      return false;
    } finally {
      api.close();
    }
  }

  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
    currentUser = null;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } on Object {
      // A storage plugin failure must not keep the current user in memory.
    }
  }
}
