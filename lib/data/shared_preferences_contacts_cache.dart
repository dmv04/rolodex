import 'dart:convert';

import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contacts_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesContactsCache implements ContactsCache {
  SharedPreferencesContactsCache(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'contacts_cache_v1';

  @override
  Future<List<Contact>?> read() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return null;

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Contact.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> save(List<Contact> contacts) async {
    await _prefs.setString(
      _key,
      jsonEncode(contacts.map((c) => c.toJson()).toList()),
    );
  }

  @override
  Future<void> clear() => _prefs.remove(_key);
}
