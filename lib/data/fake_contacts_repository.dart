import 'dart:math';

import 'package:rolodex/data/api/api_failure.dart';
import 'package:rolodex/data/contact.dart';
import 'package:rolodex/data/contact_group.dart';
import 'package:rolodex/data/contacts_repository.dart';

class FakeContactsRepository implements ContactsRepository {
  FakeContactsRepository({
    this.delay = const Duration(milliseconds: 1500),
    bool Function()? shouldFail,
    bool Function()? shouldFailCreate,
  }) : _shouldFail = shouldFail ?? (() => _random.nextDouble() < 0.3),
       _shouldFailCreate =
           shouldFailCreate ?? shouldFail ?? (() => _random.nextDouble() < 0.3);

  final Duration delay;
  final bool Function() _shouldFail;
  final bool Function() _shouldFailCreate;
  static final Random _random = Random();
  int _nextId = 1000;

  @override
  Future<List<ContactGroup>> fetchGroups() async {
    await Future.delayed(delay);
    if (_shouldFail()) throw const NetworkFailure();
    return generateSeedData();
  }

  @override
  Future<Contact> createContact(Contact contact) async {
    await Future.delayed(delay);
    if (_shouldFailCreate()) throw const NetworkFailure();

    return Contact(
      id: _nextId++,
      firstName: contact.firstName,
      middleName: contact.middleName,
      lastName: contact.lastName,
      suffix: contact.suffix,
      phone: contact.phone,
      email: contact.email,
    );
  }
}
