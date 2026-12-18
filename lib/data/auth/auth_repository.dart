import 'dart:async';

import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth/auth_api.dart';
import 'package:rolodex/data/auth/auth_user.dart';
import 'package:rolodex/data/auth/auth_user_cache.dart';
import 'package:rolodex/data/auth/token_storage.dart';
import 'package:rolodex/data/contacts_cache.dart';

class AuthRepository {
  AuthRepository(
    this._api,
    this._tokenStorage,
    this._userCache,
    this._contactsCache,
  );

  final AuthApi _api;
  final TokenStorage _tokenStorage;
  final AuthUserCache _userCache;
  final ContactsCache _contactsCache;

  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    final result = await _api.login(username: username, password: password);

    await _tokenStorage.saveTokens(
      accessToken: result.tokens.accessToken,
      refreshToken: result.tokens.refreshToken,
    );
    await _userCache.save(result.user);
    return result.user;
  }

  Future<AuthUser?> restoreSession() async {
    final accessToken = await _tokenStorage.readAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      await _clearSession();
      return null;
    }

    try {
      final user = await _api.me(accessToken);
      await _userCache.save(user);
      return user;
    } on RequestFailure catch (failure) {
      if (failure.statusCode == 401) {
        await _clearSession();
        return null;
      }
      rethrow;
    } on ApiFailure catch (failure) {
      final canUseCache =
          failure is NetworkFailure ||
          failure is TimeoutFailure ||
          failure is ServerFailure;

      if (canUseCache) {
        final cachedUser = await _userCache.read();
        if (cachedUser != null) return cachedUser;
      }

      rethrow;
    }
  }

  Future<void> logout() async {
    final accessToken = await _tokenStorage.readAccessToken();

    await _clearSession();

    if (accessToken == null || accessToken.isEmpty) return;

    unawaited(_logoutOnServer(accessToken));
  }

  Future<void> _logoutOnServer(String accessToken) async {
    try {
      await _api.logout(accessToken);
    } on ApiFailure {
      // Сервер недоступен или токен уже истёк —
      // локальный выход уже выполнен.
    }
  }

  Future<void> _clearSession() async {
    await Future.wait([
      _tokenStorage.clear(),
      _userCache.clear(),
      _contactsCache.clear(),
    ]);
  }
}
