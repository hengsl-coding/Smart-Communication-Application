import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/core/storage/local_store.dart';
import 'package:smart_communication_app/features/contacts/data/contact_repository.dart';
import 'package:smart_communication_app/features/contacts/data/local_contact_repository.dart';

import '../../helpers/contact_factory.dart';

void main() {
  late LocalContactRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository =
        LocalContactRepository(LocalStore(await SharedPreferences.getInstance()));
  });

  Matcher throwsContactError(ContactError error) => throwsA(
      isA<ContactException>().having((e) => e.error, 'error', error));

  test('rejects a duplicate phone number among active contacts', () async {
    await repository.saveContact(buildContact(id: 'a'));
    expect(
      repository.saveContact(buildContact(id: 'b')),
      throwsContactError(ContactError.duplicatePhone),
    );
  });

  test('allows reusing the phone number of a removed contact', () async {
    await repository.saveContact(buildContact(id: 'a', phone: '+60111111111'));
    await repository.saveContact(buildContact(id: 'b'));
    await repository.removeContact('elder-1', 'b');

    await repository.saveContact(buildContact(id: 'c'));
    final active = await repository.getActiveContacts('elder-1');
    expect(active.map((c) => c.contactId), unorderedEquals(['a', 'c']));
  });

  test('keeps at most one primary contact', () async {
    await repository.saveContact(buildContact(id: 'a', isPrimary: true));
    await repository.saveContact(
        buildContact(id: 'b', phone: '+60122222222', isPrimary: true));

    final primaries = (await repository.getActiveContacts('elder-1'))
        .where((c) => c.isPrimary);
    expect(primaries.map((c) => c.contactId), ['b']);
  });

  test('setPrimary promotes the contact to an emergency contact', () async {
    await repository.saveContact(buildContact(id: 'a', isPrimary: true));
    await repository.saveContact(
        buildContact(id: 'b', phone: '+60122222222', isEmergency: false));

    await repository.setPrimary('elder-1', 'b');

    final contacts = await repository.getActiveContacts('elder-1');
    final b = contacts.singleWhere((c) => c.contactId == 'b');
    expect(b.isPrimary, isTrue);
    expect(b.isEmergencyContact, isTrue);
    expect(contacts.singleWhere((c) => c.contactId == 'a').isPrimary, isFalse);
  });

  test('cannot remove or downgrade the last emergency contact', () async {
    await repository.saveContact(buildContact(id: 'a'));

    expect(repository.removeContact('elder-1', 'a'),
        throwsContactError(ContactError.lastEmergencyContact));
    expect(repository.saveContact(buildContact(id: 'a', isEmergency: false)),
        throwsContactError(ContactError.lastEmergencyContact));
  });

  test("contacts are isolated per elderly user", () async {
    await repository.saveContact(buildContact(id: 'a'));
    await repository.saveContact(buildContact(id: 'b', elderlyUserId: 'elder-2'));

    expect((await repository.getActiveContacts('elder-1')).single.contactId, 'a');
  });

  test('watchActiveContacts emits after each change', () async {
    final emissions = repository.watchActiveContacts('elder-1');
    expectLater(
      emissions.map((list) => list.length),
      emitsInOrder([0, 1, 2]),
    );
    await Future<void>.delayed(Duration.zero);
    await repository.saveContact(buildContact(id: 'a'));
    await repository.saveContact(buildContact(id: 'b', phone: '+60122222222'));
  });
}
