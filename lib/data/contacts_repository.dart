import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contact_group.dart';

abstract class ContactsRepository {
  Future<List<ContactGroup>> fetchGroups();
  Future<Contact> createContact(Contact contact);
}
