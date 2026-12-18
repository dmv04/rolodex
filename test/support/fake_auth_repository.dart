import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth/auth_repository.dart';
import 'package:rolodex/data/auth/auth_user.dart';

const testAuthUser = AuthUser(
  id: 1,
  email: 'emily.johnson@x.dummyjson.com',
  firstName: 'Emily',
  lastName: 'Johnson',
  gender: 'female',
  image: 'https://dummyjson.com/icon/emilys/128',
);

/// Fake-репозиторий для виджет-тестов.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? user}) : _user = user ?? testAuthUser;

  FakeAuthRepository.unauthenticated() : _user = null;

  AuthUser? _user;
  ApiFailure? loginFailure;
  ApiFailure? restoreFailure;
  int loginCalls = 0;
  int logoutCalls = 0;
  String? lastUsername;
  String? lastPassword;

  @override
  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    loginCalls++;
    lastUsername = username;
    lastPassword = password;

    final failure = loginFailure;
    if (failure != null) throw failure;

    _user = testAuthUser;
    return testAuthUser;
  }

  @override
  Future<AuthUser?> restoreSession() async {
    final failure = restoreFailure;
    if (failure != null) throw failure;
    return _user;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    _user = null;
  }
}
