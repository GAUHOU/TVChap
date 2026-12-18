import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api/api_client.dart';

class AuthState {
  AuthState._();

  static final AuthState instance = AuthState._();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: false,
      migrateOnAlgorithmChange: true,
    ),
  );
  static const _accessKey = 'tvchap.access_token';
  static const _refreshKey = 'tvchap.refresh_token';
  static const _authenticatedBeforeKey = 'tvchap.authenticated_before';
  static const _guestIdKey = 'tvchap.guest_id';

  String? accessToken;
  String? refreshToken;
  Map<String, dynamic>? currentUser;
  bool hasAuthenticatedBefore = false;
  bool sessionStorageUnavailable = false;

  Future<String> ensureGuestId() async {
    try {
      final saved = await _storage.read(key: _guestIdKey);
      if (saved != null && saved.isNotEmpty) return saved;
      final guestId = _createGuestId();
      await _storage.write(key: _guestIdKey, value: guestId);
      return guestId;
    } on Object {
      // Use an in-memory id for this app session if secure storage is unavailable.
      return _fallbackGuestId ??= _createGuestId();
    }
  }

  String? _fallbackGuestId;

  String _createGuestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<bool> storeTokens(Map<String, dynamic> response) async {
    accessToken = response['access_token'] as String?;
    refreshToken = response['refresh_token'] as String?;
    currentUser = response['user'] is Map
        ? Map<String, dynamic>.from(response['user'] as Map)
        : currentUser;
    hasAuthenticatedBefore = true;
    sessionStorageUnavailable = false;

    try {
      await _storage.write(key: _authenticatedBeforeKey, value: 'true');
      if (refreshToken != null) {
        await _storage.write(key: _refreshKey, value: refreshToken);
      } else {
        await _storage.delete(key: _refreshKey);
      }
      if (accessToken != null) {
        await _storage.write(key: _accessKey, value: accessToken);
      } else {
        await _storage.delete(key: _accessKey);
      }
      return accessToken != null && refreshToken != null;
    } on Object {
      sessionStorageUnavailable = true;
      return false;
    }
  }

  Future<bool> restoreSession() async {
    try {
      accessToken = await _storage.read(key: _accessKey);
      refreshToken = await _storage.read(key: _refreshKey);
      hasAuthenticatedBefore =
          await _storage.read(key: _authenticatedBeforeKey) == 'true';
      if (accessToken != null || refreshToken != null) {
        hasAuthenticatedBefore = true;
        await _storage.write(key: _authenticatedBeforeKey, value: 'true');
      }
    } on Object {
      sessionStorageUnavailable = true;
      return false;
    }
    if (_accessTokenIsValid(accessToken)) return true;
    if (refreshToken == null || refreshToken!.isEmpty) {
      return false;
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
      // Storage survives transient DNS, socket, TLS, or plugin failures. Keep
      // the refresh token so the next app start can retry the refresh.
      return accessToken != null && accessToken!.isNotEmpty;
    } finally {
      api.close();
    }
  }

  Future<String?> refreshAccessToken() async {
    if (refreshToken == null || refreshToken!.isEmpty) {
      try {
        refreshToken = await _storage.read(key: _refreshKey);
      } on Object {
        sessionStorageUnavailable = true;
      }
    }
    final token = refreshToken;
    if (token == null || token.isEmpty) return null;

    final api = ApiClient();
    try {
      final response =
          await api.post(
                'auth/refresh',
                body: {'refresh_token': token},
                bearerToken: accessToken,
              )
              as Map<String, dynamic>;
      await storeTokens(response);
      return accessToken;
    } on ApiException catch (error) {
      if (error.statusCode == 401) await clearTokens();
      rethrow;
    } finally {
      api.close();
    }
  }

  bool _accessTokenIsValid(String? token) {
    if (token == null || token.isEmpty) return false;
    final parts = token.split('.');
    if (parts.length != 3) return false;
    try {
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (claims is! Map<String, dynamic>) return false;
      final expiry = claims['exp'];
      if (expiry is! num) return false;
      final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return expiry > nowSeconds + 30;
    } on Object {
      return false;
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
