import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/fake_contacts_repository.dart';
import 'package:rolodex/main.dart';

import 'support/fake_auth_repository.dart';

FakeContactsRepository buildContactsRepository() {
  return FakeContactsRepository(delay: Duration.zero, shouldFail: () => false);
}

Future<void> pumpApp(
  WidgetTester tester, {
  required FakeAuthRepository authRepository,
}) async {
  await tester.pumpWidget(
    RolodexApp(
      authRepository: authRepository,
      contactsRepository: buildContactsRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> submitLogin(
  WidgetTester tester, {
  required String username,
  required String password,
}) async {
  final fields = find.byType(CupertinoTextField);
  await tester.enterText(fields.at(0), username);
  await tester.enterText(fields.at(1), password);
  await tester.pumpAndSettle();

  await tester.tap(find.text('Войти'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('без сессии показывает экран входа', (tester) async {
    await pumpApp(tester, authRepository: FakeAuthRepository.unauthenticated());

    expect(find.text('Вход'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Списки'), findsNothing);
  });

  testWidgets('ошибка восстановления сессии показывается на экране входа', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository.unauthenticated()
      ..restoreFailure = const NetworkFailure();
    await pumpApp(tester, authRepository: authRepository);

    expect(find.text('Вход'), findsOneWidget);
    expect(find.text('Нет соединения с интернетом'), findsOneWidget);
    expect(find.text('Списки'), findsNothing);
  });

  testWidgets('пустые поля показывают ошибки и не вызывают вход', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository.unauthenticated();
    await pumpApp(tester, authRepository: authRepository);

    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(authRepository.loginCalls, 0);
    expect(find.text('Введите логин'), findsOneWidget);
    expect(find.text('Введите пароль'), findsWidgets);
    expect(find.text('Вход'), findsOneWidget);
  });

  testWidgets('успешный вход открывает списки и передаёт данные в Cubit', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository.unauthenticated();
    await pumpApp(tester, authRepository: authRepository);

    await submitLogin(tester, username: 'emilys', password: 'emilyspass');

    expect(authRepository.loginCalls, 1);
    expect(authRepository.lastUsername, 'emilys');
    expect(authRepository.lastPassword, 'emilyspass');
    expect(find.text('Списки'), findsOneWidget);
    expect(find.text('Друзья'), findsOneWidget);
    expect(find.text('Войти'), findsNothing);
  });

  testWidgets('ошибка входа показывает сообщение и остаётся на форме', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository.unauthenticated()
      ..loginFailure = const RequestFailure(401, 'Неверный логин или пароль');
    await pumpApp(tester, authRepository: authRepository);

    await submitLogin(tester, username: 'emilys', password: 'wrong');

    expect(find.text('Неверный логин или пароль'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Списки'), findsNothing);
  });

  testWidgets('подтверждённый выход возвращает на экран входа', (tester) async {
    final authRepository = FakeAuthRepository();
    await pumpApp(tester, authRepository: authRepository);

    expect(find.text('Списки'), findsOneWidget);

    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();

    expect(find.text('Выйти из аккаунта?'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoAlertDialog),
        matching: find.text('Выйти'),
      ),
    );
    await tester.pumpAndSettle();

    expect(authRepository.logoutCalls, 1);
    expect(find.text('Вход'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Списки'), findsNothing);
  });

  testWidgets('отмена выхода оставляет пользователя на списках', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository();
    await pumpApp(tester, authRepository: authRepository);

    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(authRepository.logoutCalls, 0);
    expect(find.text('Списки'), findsOneWidget);
    expect(find.text('Вход'), findsNothing);
  });
}
