import 'package:rolodex/data/auth/auth_user.dart';

abstract interface class AuthUserCache {
  Future<AuthUser?> read();
  Future<void> save(AuthUser user);
  Future<void> clear();
}
