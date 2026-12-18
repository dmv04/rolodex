import 'package:flutter_test/flutter_test.dart';
import 'package:rolodex/data/auth/auth_user.dart';
import 'package:rolodex/data/auth/shared_preferences_auth_user_cache.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/shared_preferences_contacts_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _user = AuthUser(
  id: 1,
  email: 'emily.johnson@x.dummyjson.com',
  firstName: 'Emily',
  lastName: 'Johnson',
  gender: 'female',
  image: 'https://dummyjson.com/icon/emilys/128',
);

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  group('SharedPreferencesAuthUserCache', () {
    test('сохраняет, читает и очищает пользователя', () async {
      final cache = SharedPreferencesAuthUserCache(prefs);

      expect(await cache.read(), isNull);

      await cache.save(_user);
      expect(await cache.read(), _user);

      await cache.clear();
      expect(await cache.read(), isNull);
    });

    test('битый JSON очищает кэш и возвращает null', () async {
      final cache = SharedPreferencesAuthUserCache(prefs);
      await prefs.setString('auth_user_cache_v1', '{not json');

      expect(await cache.read(), isNull);
      expect(await prefs.getString('auth_user_cache_v1'), isNull);
    });

    test('неожиданная структура очищает кэш и возвращает null', () async {
      final cache = SharedPreferencesAuthUserCache(prefs);
      await prefs.setString('auth_user_cache_v1', '{"id":"oops"}');

      expect(await cache.read(), isNull);
      expect(await prefs.getString('auth_user_cache_v1'), isNull);
    });
  });

  group('SharedPreferencesContactsCache', () {
    final contacts = [
      Contact(
        id: 1,
        firstName: 'Emily',
        lastName: 'Johnson',
        phone: '+81 965-431-3024',
        email: 'emily.johnson@x.dummyjson.com',
      ),
      Contact(id: 2, firstName: 'Michael', lastName: 'Williams'),
    ];

    test('сохраняет, читает и очищает контакты', () async {
      final cache = SharedPreferencesContactsCache(prefs);

      expect(await cache.read(), isNull);

      await cache.save(contacts);
      final restored = await cache.read();
      expect(restored, hasLength(2));
      expect(restored![0].id, 1);
      expect(restored[0].firstName, 'Emily');
      expect(restored[0].lastName, 'Johnson');
      expect(restored[0].phone, '+81 965-431-3024');
      expect(restored[0].email, 'emily.johnson@x.dummyjson.com');
      expect(restored[1].phone, isNull);

      await cache.clear();
      expect(await cache.read(), isNull);
    });

    test('битый JSON очищает кэш и возвращает null', () async {
      final cache = SharedPreferencesContactsCache(prefs);
      await prefs.setString('contacts_cache_v1', '[not json');

      expect(await cache.read(), isNull);
      expect(await prefs.getString('contacts_cache_v1'), isNull);
    });

    test('неожиданная структура очищает кэш и возвращает null', () async {
      final cache = SharedPreferencesContactsCache(prefs);
      await prefs.setString('contacts_cache_v1', '[{"id":"oops"}]');

      expect(await cache.read(), isNull);
      expect(await prefs.getString('contacts_cache_v1'), isNull);
    });
  });
}
