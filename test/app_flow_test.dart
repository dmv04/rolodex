import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rolodex/data/fake_contacts_repository.dart';
import 'package:rolodex/main.dart';

import 'support/fake_auth_repository.dart';

void main() {
  testWidgets('добавление контакта в «Друзья»', (tester) async {
    await tester.pumpWidget(
      RolodexApp(
        authRepository: FakeAuthRepository(),
        contactsRepository: FakeContactsRepository(
          delay: Duration.zero,
          shouldFail: () => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Друзья'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();

    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), 'Иван');
    await tester.enterText(fields.at(1), 'Иванов');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.text('Иван Иванов'), findsOneWidget);
  });

  testWidgets('ошибка сохранения показывает диалог и не добавляет контакт', (
    tester,
  ) async {
    await tester.pumpWidget(
      RolodexApp(
        authRepository: FakeAuthRepository(),
        contactsRepository: FakeContactsRepository(
          delay: Duration.zero,
          shouldFail: () => false,
          shouldFailCreate: () => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Друзья'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.add));
    await tester.pumpAndSettle();

    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), 'Иван');
    await tester.enterText(fields.at(1), 'Иванов');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось сохранить'), findsOneWidget);
    expect(find.text('Нет соединения с интернетом'), findsOneWidget);
    expect(find.text('Иван Иванов'), findsNothing);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Друзья'), findsOneWidget);
  });
}
