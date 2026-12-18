import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth_cubit.dart';
import 'package:rolodex/data/auth_state.dart';

import 'support/fake_auth_repository.dart';

void main() {
  test('начальное состояние — AuthChecking', () async {
    final cubit = AuthCubit(FakeAuthRepository());
    expect(cubit.state, const AuthChecking());
    await cubit.close();
  });

  group('checkSession', () {
    blocTest<AuthCubit, AuthState>(
      'без сессии эмитит AuthUnauthenticated',
      build: () => AuthCubit(FakeAuthRepository.unauthenticated()),
      act: (cubit) => cubit.checkSession(),
      skip: 1,
      expect: () => [const AuthUnauthenticated()],
    );

    blocTest<AuthCubit, AuthState>(
      'с сессией эмитит AuthAuthenticated',
      build: () => AuthCubit(FakeAuthRepository()),
      act: (cubit) => cubit.checkSession(),
      skip: 1,
      expect: () => [const AuthAuthenticated(testAuthUser)],
    );

    blocTest<AuthCubit, AuthState>(
      'ошибку восстановления показывает в AuthUnauthenticated',
      build: () {
        final repository = FakeAuthRepository.unauthenticated()
          ..restoreFailure = const NetworkFailure();
        return AuthCubit(repository);
      },
      act: (cubit) => cubit.checkSession(),
      skip: 1,
      expect: () => [
        const AuthUnauthenticated(message: 'Нет соединения с интернетом'),
      ],
    );
  });

  group('login', () {
    blocTest<AuthCubit, AuthState>(
      'успешный вход: AuthLoggingIn, затем AuthAuthenticated',
      build: () {
        final repository = FakeAuthRepository.unauthenticated();
        return AuthCubit(repository);
      },
      act: (cubit) => cubit.login('emilys', 'emilyspass'),
      expect: () => [
        const AuthLoggingIn(),
        const AuthAuthenticated(testAuthUser),
      ],
      verify: (cubit) {
        // Проверяем, что Cubit передал данные в репозиторий.
        expect(cubit.state, const AuthAuthenticated(testAuthUser));
      },
    );

    blocTest<AuthCubit, AuthState>(
      'ошибка входа: AuthLoggingIn, затем AuthUnauthenticated с текстом',
      build: () {
        final repository = FakeAuthRepository.unauthenticated()
          ..loginFailure = const RequestFailure(401, 'Invalid credentials');
        return AuthCubit(repository);
      },
      act: (cubit) => cubit.login('emilys', 'wrong'),
      expect: () => [
        const AuthLoggingIn(),
        const AuthUnauthenticated(message: 'Invalid credentials'),
      ],
    );

    test('передаёт username и password в репозиторий', () async {
      final repository = FakeAuthRepository.unauthenticated();
      final cubit = AuthCubit(repository);

      await cubit.login('emilys', 'emilyspass');

      expect(repository.loginCalls, 1);
      expect(repository.lastUsername, 'emilys');
      expect(repository.lastPassword, 'emilyspass');
      await cubit.close();
    });
  });

  group('logout', () {
    blocTest<AuthCubit, AuthState>(
      'вызывает репозиторий и эмитит AuthUnauthenticated',
      build: () => AuthCubit(FakeAuthRepository()),
      seed: () => const AuthAuthenticated(testAuthUser),
      act: (cubit) => cubit.logout(),
      expect: () => [const AuthUnauthenticated()],
      verify: (cubit) {
        expect(cubit.state, const AuthUnauthenticated());
      },
    );

    test('вызывает logout у репозитория', () async {
      final repository = FakeAuthRepository();
      final cubit = AuthCubit(repository);
      await cubit.checkSession();

      await cubit.logout();

      expect(repository.logoutCalls, 1);
      await cubit.close();
    });
  });
}
