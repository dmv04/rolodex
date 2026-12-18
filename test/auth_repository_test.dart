import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/auth/auth_api.dart';
import 'package:rolodex/data/auth/auth_repository.dart';
import 'package:rolodex/data/auth/auth_user.dart';
import 'package:rolodex/data/auth/auth_user_cache.dart';
import 'package:rolodex/data/auth/token_storage.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contacts_cache.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

const _testUser = AuthUser(
  id: 1,
  email: 'emily.johnson@x.dummyjson.com',
  firstName: 'Emily',
  lastName: 'Johnson',
  gender: 'female',
  image: 'https://dummyjson.com/icon/emilys/128',
);

final _userJson = _testUser.toJson();

final _loginJson = {
  ..._userJson,
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
};

AuthRepository _buildRepository(
  MockClient mock, {
  required _FakeTokenStorage tokens,
  required _FakeAuthUserCache users,
  required _FakeContactsCache contacts,
}) {
  return AuthRepository(
    AuthApi(ApiClient(client: mock, baseUrl: 'https://example.com')),
    tokens,
    users,
    contacts,
  );
}

void main() {
  late _FakeTokenStorage tokens;
  late _FakeAuthUserCache users;
  late _FakeContactsCache contacts;

  setUp(() {
    tokens = _FakeTokenStorage();
    users = _FakeAuthUserCache();
    contacts = _FakeContactsCache();
  });

  group('AuthRepository.login', () {
    test(
      'отправляет username/password и сохраняет токены и пользователя',
      () async {
        late http.Request captured;
        final repository = _buildRepository(
          MockClient((request) async {
            captured = request;
            return http.Response(
              jsonEncode(_loginJson),
              200,
              headers: _jsonHeaders,
            );
          }),
          tokens: tokens,
          users: users,
          contacts: contacts,
        );

        final user = await repository.login(
          username: 'emilys',
          password: 'emilyspass',
        );

        expect(captured.method, 'POST');
        expect(captured.url.path, '/auth/login');
        expect(jsonDecode(captured.body), {
          'username': 'emilys',
          'password': 'emilyspass',
        });
        expect(user, _testUser);
        expect(tokens.accessToken, 'access-1');
        expect(tokens.refreshToken, 'refresh-1');
        expect(users.user, _testUser);
      },
    );

    test('при 401 не сохраняет токены и пользователя', () async {
      final repository = _buildRepository(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Invalid credentials'}),
            401,
            headers: _jsonHeaders,
          ),
        ),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      await expectLater(
        repository.login(username: 'emilys', password: 'wrong'),
        throwsA(isA<RequestFailure>()),
      );

      expect(tokens.accessToken, isNull);
      expect(users.user, isNull);
    });
  });

  group('AuthRepository.restoreSession', () {
    test('без accessToken очищает сессию и возвращает null', () async {
      users.user = _testUser;
      contacts.contacts = [Contact(id: 1, firstName: 'A', lastName: 'B')];

      final repository = _buildRepository(
        MockClient((_) async => fail('HTTP не должен вызываться')),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokens.clearCalls, 1);
      expect(users.user, isNull);
      expect(contacts.contacts, isNull);
    });

    test('успешно вызывает /auth/me с Bearer и обновляет кэш', () async {
      tokens.accessToken = 'access-1';
      final repository = _buildRepository(
        MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/auth/me');
          expect(request.headers['Authorization'], 'Bearer access-1');
          return http.Response(
            jsonEncode(_userJson),
            200,
            headers: _jsonHeaders,
          );
        }),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      expect(await repository.restoreSession(), _testUser);
      expect(users.user, _testUser);
      expect(tokens.accessToken, 'access-1');
    });

    test('при 401 очищает токены, пользователя и контакты', () async {
      tokens.accessToken = 'expired';
      users.user = _testUser;
      contacts.contacts = [Contact(id: 1, firstName: 'A', lastName: 'B')];

      final repository = _buildRepository(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'message': 'Token expired'}),
            401,
            headers: _jsonHeaders,
          ),
        ),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      expect(await repository.restoreSession(), isNull);
      expect(tokens.accessToken, isNull);
      expect(users.user, isNull);
      expect(contacts.contacts, isNull);
    });

    test('при ошибке сети возвращает закэшированного пользователя', () async {
      tokens.accessToken = 'access-1';
      users.user = _testUser;

      final repository = _buildRepository(
        MockClient((_) async => throw http.ClientException('offline')),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      expect(await repository.restoreSession(), _testUser);
      expect(users.user, _testUser);
    });

    test('при ошибке сети без кэша пробрасывает NetworkFailure', () async {
      tokens.accessToken = 'access-1';

      final repository = _buildRepository(
        MockClient((_) async => throw http.ClientException('offline')),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('ParseFailure не маскирует кэшем', () async {
      tokens.accessToken = 'access-1';
      users.user = _testUser;

      final repository = _buildRepository(
        MockClient((_) async => http.Response('not json', 200)),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<ParseFailure>()),
      );
    });
  });

  group('AuthRepository.logout', () {
    test('очищает токены и кэши и отправляет серверный logout', () async {
      tokens
        ..accessToken = 'access-1'
        ..refreshToken = 'refresh-1';
      users.user = _testUser;
      contacts.contacts = [Contact(id: 1, firstName: 'A', lastName: 'B')];

      late http.Request captured;
      final repository = _buildRepository(
        MockClient((request) async {
          captured = request;
          return http.Response('{}', 200, headers: _jsonHeaders);
        }),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      await repository.logout();
      await pumpEventQueue();

      expect(tokens.accessToken, isNull);
      expect(tokens.refreshToken, isNull);
      expect(users.user, isNull);
      expect(contacts.contacts, isNull);
      expect(captured.method, 'POST');
      expect(captured.url.path, '/auth/logout');
      expect(captured.headers['Authorization'], 'Bearer access-1');
    });

    test('очищает сессию даже при ошибке сервера', () async {
      tokens.accessToken = 'access-1';
      users.user = _testUser;
      contacts.contacts = [Contact(id: 1, firstName: 'A', lastName: 'B')];

      final repository = _buildRepository(
        MockClient((_) async => throw http.ClientException('offline')),
        tokens: tokens,
        users: users,
        contacts: contacts,
      );

      await repository.logout();
      await pumpEventQueue();

      expect(tokens.accessToken, isNull);
      expect(users.user, isNull);
      expect(contacts.contacts, isNull);
    });
  });
}

class _FakeTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  int clearCalls = 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
    clearCalls++;
  }
}

class _FakeAuthUserCache implements AuthUserCache {
  AuthUser? user;
  int clearCalls = 0;

  @override
  Future<AuthUser?> read() async => user;

  @override
  Future<void> save(AuthUser user) async {
    this.user = user;
  }

  @override
  Future<void> clear() async {
    user = null;
    clearCalls++;
  }
}

class _FakeContactsCache implements ContactsCache {
  List<Contact>? contacts;
  int clearCalls = 0;

  @override
  Future<List<Contact>?> read() async => contacts;

  @override
  Future<void> save(List<Contact> contacts) async {
    this.contacts = contacts;
  }

  @override
  Future<void> clear() async {
    contacts = null;
    clearCalls++;
  }
}
