import 'dart:convert';

import 'package:rolodex/data/auth/auth_user.dart';
import 'package:rolodex/data/auth/auth_user_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesAuthUserCache implements AuthUserCache {
  SharedPreferencesAuthUserCache(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'auth_user_cache_v1';

  @override
  Future<AuthUser?> read() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return null;

    try {
      return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> save(AuthUser user) async {
    await _prefs.setString(_key, jsonEncode(user.toJson()));
  }

  @override
  Future<void> clear() => _prefs.remove(_key);
}
