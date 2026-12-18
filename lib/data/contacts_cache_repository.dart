import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contact_group.dart';
import 'package:rolodex/data/contacts_cache.dart';
import 'package:rolodex/data/contacts_repository.dart';

class CachedContactsRepository implements ContactsRepository {
  CachedContactsRepository(this._remote, this._cache);

  final ContactsRepository _remote;
  final ContactsCache _cache;

  @override
  Future<List<ContactGroup>> fetchGroups() async {
    try {
      final groups = await _remote.fetchGroups();
      final contacts = groups.firstWhere((group) => group.id == 0).contacts;
      await _cache.save(contacts);
      return groups;
    } on ApiFailure catch (failure) {
      final canUseCache =
          failure is NetworkFailure ||
          failure is TimeoutFailure ||
          failure is ServerFailure;

      if (!canUseCache) rethrow;

      final contacts = await _cache.read();
      if (contacts != null) return _groupsFrom(contacts);

      rethrow;
    }
  }

  @override
  Future<Contact> createContact(Contact contact) async {
    final saved = await _remote.createContact(contact);

    final cached = await _cache.read();
    if (cached != null) {
      await _cache.save([...cached, saved]);
    }

    return saved;
  }

  List<ContactGroup> _groupsFrom(List<Contact> contacts) {
    return [
      ContactGroup(
        id: 0,
        permanent: true,
        label: 'Все контакты',
        title: 'Контакты',
        contacts: [...contacts],
      ),
      ContactGroup(id: 1, label: 'Друзья'),
      ContactGroup(id: 2, label: 'Работа'),
    ];
  }
}
