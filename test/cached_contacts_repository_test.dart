import 'package:flutter_test/flutter_test.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/contacts_cache_repository.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contact_group.dart';
import 'package:rolodex/data/contacts_cache.dart';
import 'package:rolodex/data/contacts_repository.dart';

List<ContactGroup> buildGroups(List<Contact> contacts) {
  return [
    ContactGroup(
      id: 0,
      permanent: true,
      label: 'Все контакты',
      title: 'Контакты',
      contacts: contacts,
    ),
    ContactGroup(id: 1, label: 'Друзья'),
    ContactGroup(id: 2, label: 'Работа'),
  ];
}

void main() {
  final alice = Contact(id: 1, firstName: 'Alice', lastName: 'Adams');
  final bob = Contact(id: 2, firstName: 'Bob', lastName: 'Brown');

  late _FakeRemoteRepository remote;
  late _FakeContactsCache cache;
  late CachedContactsRepository repository;

  setUp(() {
    remote = _FakeRemoteRepository();
    cache = _FakeContactsCache();
    repository = CachedContactsRepository(remote, cache);
  });

  group('fetchGroups', () {
    test('при успехе сохраняет контакты в кэш и возвращает группы', () async {
      remote.groups = buildGroups([alice, bob]);

      final groups = await repository.fetchGroups();

      expect(remote.fetchCalls, 1);
      expect(groups, hasLength(3));
      expect(groups[0].contacts.map((c) => c.id), [1, 2]);
      expect(cache.contacts?.map((c) => c.id), [1, 2]);
      expect(cache.saveCalls, 1);
    });

    for (final failure in <ApiFailure>[
      const NetworkFailure(),
      const TimeoutFailure(),
      const ServerFailure(500),
    ]) {
      test('${failure.runtimeType}: возвращает контакты из кэша', () async {
        remote.fetchFailure = failure;
        cache.contacts = [alice, bob];

        final groups = await repository.fetchGroups();

        expect(remote.fetchCalls, 1);
        expect(groups[0].contacts.map((c) => c.id), [1, 2]);
        expect(groups[0].permanent, isTrue);
        expect(cache.saveCalls, 0);
      });
    }

    test('ошибка сети без кэша пробрасывается', () async {
      remote.fetchFailure = const NetworkFailure();

      await expectLater(
        repository.fetchGroups(),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('401 не маскируется кэшем', () async {
      remote.fetchFailure = const RequestFailure(401, 'Unauthorized');
      cache.contacts = [alice];

      await expectLater(
        repository.fetchGroups(),
        throwsA(isA<RequestFailure>()),
      );
      expect(cache.contacts, [alice]);
    });

    test('ParseFailure не маскируется кэшем', () async {
      remote.fetchFailure = const ParseFailure();
      cache.contacts = [alice];

      await expectLater(repository.fetchGroups(), throwsA(isA<ParseFailure>()));
    });
  });

  group('createContact', () {
    test('после успешного POST добавляет контакт в существующий кэш', () async {
      final saved = Contact(id: 10, firstName: 'Ivan', lastName: 'Ivanov');
      remote.createdContact = saved;
      cache.contacts = [alice];

      final result = await repository.createContact(
        Contact(id: 0, firstName: 'Ivan', lastName: 'Ivanov'),
      );

      expect(result, saved);
      expect(cache.contacts?.map((c) => c.id), [1, 10]);
      expect(cache.saveCalls, 1);
    });

    test('если кэша нет, не сохраняет только что созданный контакт', () async {
      final saved = Contact(id: 10, firstName: 'Ivan', lastName: 'Ivanov');
      remote.createdContact = saved;

      final result = await repository.createContact(
        Contact(id: 0, firstName: 'Ivan', lastName: 'Ivanov'),
      );

      expect(result, saved);
      expect(cache.contacts, isNull);
      expect(cache.saveCalls, 0);
    });

    test('ошибка создания не меняет кэш', () async {
      remote.createFailure = const NetworkFailure();
      cache.contacts = [alice];

      await expectLater(
        repository.createContact(
          Contact(id: 0, firstName: 'Ivan', lastName: 'Ivanov'),
        ),
        throwsA(isA<NetworkFailure>()),
      );
      expect(cache.contacts, [alice]);
    });
  });
}

class _FakeRemoteRepository implements ContactsRepository {
  List<ContactGroup> groups = [];
  ApiFailure? fetchFailure;
  ApiFailure? createFailure;
  Contact? createdContact;
  int fetchCalls = 0;
  int createCalls = 0;

  @override
  Future<List<ContactGroup>> fetchGroups() async {
    fetchCalls++;
    final failure = fetchFailure;
    if (failure != null) throw failure;
    return groups;
  }

  @override
  Future<Contact> createContact(Contact contact) async {
    createCalls++;
    final failure = createFailure;
    if (failure != null) throw failure;
    return createdContact ?? contact;
  }
}

class _FakeContactsCache implements ContactsCache {
  List<Contact>? contacts;
  int saveCalls = 0;

  @override
  Future<List<Contact>?> read() async => contacts;

  @override
  Future<void> save(List<Contact> contacts) async {
    saveCalls++;
    this.contacts = contacts;
  }

  @override
  Future<void> clear() async {
    contacts = null;
  }
}
