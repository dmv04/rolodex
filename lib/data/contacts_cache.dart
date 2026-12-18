import 'package:rolodex/data/contact.dart';

abstract interface class ContactsCache {
  Future<List<Contact>?> read();
  Future<void> save(List<Contact> contacts);
  Future<void> clear();
}
