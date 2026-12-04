import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/api/api_failure.dart';

void main() {
  ApiClient buildClient(
    MockClient mock, {
    Duration timeout = const Duration(seconds: 1),
  }) {
    final client = ApiClient(
      client: mock,
      baseUrl: 'https://example.com',
      timeout: timeout,
    );
    addTearDown(client.close);
    return client;
  }

  group('ApiClient.get', () {
    test('декодирует JSON и передаёт query-параметры', () async {
      late Uri requestedUri;
      final client = buildClient(
        MockClient((request) async {
          requestedUri = request.url;
          return http.Response(
            '{"users":[{"id":1}]}',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final body = await client.get('users', query: {'limit': '0'});

      expect(requestedUri.path, '/users');
      expect(requestedUri.queryParameters['limit'], '0');
      expect(body, isA<Map<String, dynamic>>());
      expect((body as Map<String, dynamic>)['users'], hasLength(1));
    });

    test('кидает RequestFailure с сообщением сервера при 4xx', () async {
      final client = buildClient(
        MockClient(
          (_) async => http.Response(
            '{"message":"Bad request"}',
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );

      await expectLater(
        client.get('/users'),
        throwsA(
          isA<RequestFailure>()
              .having((failure) => failure.statusCode, 'statusCode', 400)
              .having((failure) => failure.message, 'message', 'Bad request'),
        ),
      );
    });

    test('кидает ServerFailure при 5xx', () async {
      final client = buildClient(
        MockClient((_) async => http.Response('server error', 503)),
      );

      await expectLater(
        client.get('/users'),
        throwsA(
          isA<ServerFailure>().having(
            (failure) => failure.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
    });

    test('кидает ParseFailure при некорректном JSON', () async {
      final client = buildClient(
        MockClient((_) async => http.Response('not json', 200)),
      );

      await expectLater(client.get('/users'), throwsA(isA<ParseFailure>()));
    });

    test('возвращает null для пустого тела', () async {
      final client = buildClient(
        MockClient((_) async => http.Response('', 204)),
      );

      await expectLater(client.get('/empty'), completion(isNull));
    });

    test('кидает TimeoutFailure, если сервер не ответил вовремя', () async {
      final client = buildClient(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('{}', 200);
        }),
        timeout: const Duration(milliseconds: 10),
      );

      await expectLater(client.get('/slow'), throwsA(isA<TimeoutFailure>()));
    });

    test('кидает NetworkFailure при ошибке транспорта', () async {
      final client = buildClient(
        MockClient((_) async => throw http.ClientException('offline')),
      );

      await expectLater(client.get('/users'), throwsA(isA<NetworkFailure>()));
    });
  });

  group('ApiClient.post', () {
    test('отправляет JSON и декодирует ответ', () async {
      late http.Request captured;
      final client = buildClient(
        MockClient((request) async {
          captured = request;
          return http.Response(
            '{"id":209,"firstName":"Иван"}',
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final body = await client.post('/users/add', body: {'firstName': 'Иван'});

      expect(captured.method, 'POST');
      expect(captured.url.path, '/users/add');
      expect(captured.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(captured.body), {'firstName': 'Иван'});
      expect((body as Map<String, dynamic>)['id'], 209);
    });
  });
}
