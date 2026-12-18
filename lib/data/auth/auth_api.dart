import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth/auth_user.dart';

class AuthApi {
  AuthApi(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthResult> login({
    required String username,
    required String password,
  }) async {
    final body = await _apiClient.post(
      '/auth/login',
      body: {'username': username, 'password': password},
    );

    try {
      final json = body as Map<String, dynamic>;
      return AuthResult(
        user: AuthUser.fromJson(json),
        tokens: AuthTokens(
          accessToken: json['accessToken'] as String,
          refreshToken: json['refreshToken'] as String?,
        ),
      );
    } on TypeError {
      throw const ParseFailure();
    }
  }

  Future<AuthUser> me(String accessToken) async {
    final body = await _apiClient.get(
      '/auth/me',
      headers: {'Authorization': 'Bearer $accessToken'},
    );

    try {
      return AuthUser.fromJson(body as Map<String, dynamic>);
    } on TypeError {
      throw const ParseFailure();
    }
  }

  Future<void> logout(String accessToken) async {
    await _apiClient.post(
      '/auth/logout',
      headers: {'Authorization': 'Bearer $accessToken'},
    );
  }
}
