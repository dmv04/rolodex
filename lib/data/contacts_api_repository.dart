import 'package:rolodex/data/api/api_client.dart';
import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contact_group.dart';
import 'package:rolodex/data/contacts_repository.dart';

class ContactsApiRepository implements ContactsRepository {
  ContactsApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ContactGroup>> fetchGroups() async {
    try {
      final body = await _api.get(
        '/users',
        query: {'limit': '0', 'select': 'id,firstName,lastName,phone,email'},
      );
      final users = (body as Map<String, dynamic>)['users'] as List<dynamic>;
      final contacts = users
          .map((e) => Contact.fromJson(e as Map<String, dynamic>))
          .toList();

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
    } on TypeError {
      throw const ParseFailure();
    }
  }

  @override
  Future<Contact> createContact(Contact contact) async {
    try {
      final body = await _api.post('/users/add', body: contact.toCreateJson());
      return Contact.fromJson(body as Map<String, dynamic>);
    } on TypeError {
      throw const ParseFailure();
    }
  }
}
