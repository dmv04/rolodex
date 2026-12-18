import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contacts_api_repository.dart';

void main() {
  ContactsApiRepository buildRepository(MockClient mock) {
    return ContactsApiRepository(
      ApiClient(client: mock, baseUrl: 'https://example.com'),
    );
  }

  group('ContactsApiRepository.fetchGroups', () {
    test(
      'запрашивает /users?limit=0 и раскладывает контакты по группам',
      () async {
        final repository = buildRepository(
          MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/users');
            expect(request.url.queryParameters['limit'], '0');
            expect(
              request.url.queryParameters['select'],
              'id,firstName,lastName,phone,email',
            );

            return http.Response(
              jsonEncode({
                'users': [
                  {
                    'id': 1,
                    'firstName': 'Emily',
                    'lastName': 'Johnson',
                    'email': 'emily@example.com',
                    'phone': '+1 555 0100',
                  },
                ],
                'total': 1,
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );

        final groups = await repository.fetchGroups();

        expect(groups, hasLength(3));
        expect(groups[0].permanent, isTrue);
        expect(groups[0].title, 'Контакты');
        expect(groups[0].contacts, hasLength(1));
        expect(groups[0].contacts.first.fullName, 'Emily Johnson');
        expect(groups[1].contacts, isEmpty);
        expect(groups[2].contacts, isEmpty);
      },
    );

    test('кидает ParseFailure, если users не список', () async {
      final repository = buildRepository(
        MockClient(
          (_) async => http.Response(
            '{"users":"oops"}',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );

      await expectLater(repository.fetchGroups(), throwsA(isA<ParseFailure>()));
    });
  });

  group('ContactsApiRepository.createContact', () {
    test('отправляет POST без id и возвращает контакт с id сервера', () async {
      late http.Request captured;
      final repository = buildRepository(
        MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({'id': 209, 'firstName': 'Иван', 'lastName': 'Иванов'}),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final created = await repository.createContact(
        Contact(
          id: 51,
          firstName: 'Иван',
          lastName: 'Иванов',
          phone: '+7 999 123-45-67',
          email: 'ivan@example.com',
        ),
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/users/add');

      final payload = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(payload.containsKey('id'), isFalse);
      expect(payload['firstName'], 'Иван');
      expect(payload['lastName'], 'Иванов');
      expect(payload['phone'], '+7 999 123-45-67');
      expect(payload['email'], 'ivan@example.com');

      expect(created.id, 209);
      expect(created.fullName, 'Иван Иванов');
    });

    test(
      'кидает ParseFailure, если ответ сервера не похож на контакт',
      () async {
        final repository = buildRepository(
          MockClient(
            (_) async => http.Response(
              '{"id":"oops"}',
              201,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );

        await expectLater(
          repository.createContact(
            Contact(id: 1, firstName: 'Иван', lastName: 'Иванов'),
          ),
          throwsA(isA<ParseFailure>()),
        );
      },
    );
  });
}
