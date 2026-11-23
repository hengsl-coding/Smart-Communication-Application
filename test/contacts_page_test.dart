import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/phone_number.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/phone_directory.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Dialler Service/dialler.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/form_validators.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// The phone directory, with a few known numbers.
class _FakeDirectory implements PhoneDirectoryRepository {
  _FakeDirectory(this.accounts);

  final Map<String, DirectoryEntry> accounts;
  bool offline = false;
  final List<String> lookedUp = [];

  @override
  Future<DirectoryEntry?> lookup(String phone) async {
    lookedUp.add(phone);
    if (offline) throw Exception('offline');
    return accounts[PhoneNumber.normalise(phone)];
  }
}

CaregiverLink _link(
  String caregiverUserId, {
  required String name,
  required String contactId,
  String phone = '+60198765432',
}) => CaregiverLink(
  elderlyUserId: 'elder-1',
  elderlyName: 'Ah Kow',
  caregiverUserId: caregiverUserId,
  caregiverName: name,
  caregiverEmail: '$caregiverUserId@example.com',
  caregiverPhone: phone,
  trustedContactId: contactId,
  relationshipType: 'Son',
  status: CaregiverLinkStatus.accepted,
  createdAt: DateTime(2026, 11, 1),
);

void main() {
  group('Phone numbers', () {
    test('Malaysian numbers are checked by their first digits', () {
      expect(PhoneNumber.isValid('012-345 6789'), isTrue);
      expect(PhoneNumber.isValid('011-2345 6789'), isTrue);
      expect(PhoneNumber.isValid('03-1234 5678'), isTrue);
      expect(PhoneNumber.isValid('04-123 4567'), isTrue);
      expect(PhoneNumber.isValid('082-123 456'), isTrue);
      // 011 needs eight more digits; 03 eight; no 02 area code.
      expect(PhoneNumber.isValid('011-234 5678'), isFalse);
      expect(PhoneNumber.isValid('03-123 4567'), isFalse);
      expect(PhoneNumber.isValid('02-1234 5678'), isFalse);
      expect(PhoneNumber.isValid('04-1234 5678'), isFalse);
    });

    test('numbers are grouped as people write them', () {
      expect(PhoneNumber.formatMalaysian('123456789'), '12-345 6789');
      expect(PhoneNumber.formatMalaysian('1123456789'), '11-2345 6789');
      expect(PhoneNumber.formatMalaysian('312345678'), '3-1234 5678');
      expect(PhoneNumber.formatMalaysian('82123456'), '82-123 456');
      expect(PhoneNumber.formatMalaysian('41234567'), '4-123 4567');
      // While typing, and extra digits dropped.
      expect(PhoneNumber.formatMalaysian('12'), '12');
      expect(PhoneNumber.formatMalaysian('1234'), '12-34');
      expect(PhoneNumber.formatMalaysian('12345678999'), '12-345 6789');
      expect(PhoneNumber.display('+60143223575'), '+60 14-322 3575');
      expect(PhoneNumber.display('+6591234567'), '+65 9123 4567');
      expect(PhoneNumber.display('+12015550123'), '+1 201 555 0123');
      expect(PhoneNumber.display('+447400123456'), '+44 7400 123456');
      // 01x other than 011 and 015 has seven more digits.
      expect(PhoneNumber.isValid('012-3456 7890'), isFalse);
      expect(PhoneNumber.isValid('015-4123 4567'), isTrue);
    });

    test('a number of one repeated digit looks made up', () {
      expect(PhoneNumber.looksMadeUp('+60122222222'), isTrue);
      expect(PhoneNumber.looksMadeUp('+601100000000'), isTrue);
      expect(PhoneNumber.looksMadeUp('+60123456789'), isFalse);
      expect(
        FormValidators.contactPhone('012-222 2222'),
        FieldError.unlikelyPhone,
      );
      expect(FormValidators.contactPhone('012-345 6789'), isNull);
    });
  });

  group('Contacts page', () {
    late ContactRepository repository;
    late _FakeDirectory directory;
    late ContactListViewModel contacts;
    var links = <CaregiverLink>[];

    setUp(() async {
      links = [];
      repository = ContactRepository(await createTestDatabase());
      directory = _FakeDirectory({
        '+60135550000': const DirectoryEntry(
          userId: 'elder-2',
          name: 'Ah Lian',
          role: UserRole.elderly,
        ),
      });
      contacts = ContactListViewModel(
        repository,
        DiallerService(FakePhoneDiallerExternal()),
        directory: directory,
      )..links = () => links;
      await repository.saveContact(
        buildContact(id: 'son', name: 'Hengsl', phone: '+60198765432'),
      );
      await repository.saveContact(
        buildContact(
          id: 'friend',
          name: 'Ah Lian',
          phone: '+60135550000',
          isEmergency: false,
        ),
      );
      await repository.saveContact(
        buildContact(
          id: 'shop',
          name: 'Barber',
          phone: '+60127778888',
          isEmergency: false,
        ),
      );
      contacts.attachUser('elder-1');
      await pumpEventQueue();
    });

    tearDown(() => contacts.dispose());

    test('every linked caregiver is listed, even two on one contact', () async {
      // Two caregiver accounts registered with the same number: one
      // contact on the phone, two links.
      links = [
        _link('carer-1', name: 'Hengsl', contactId: 'son'),
        _link('carer-2', name: 'Hengsl (work)', contactId: 'son'),
        _link('carer-3', name: 'Siew', contactId: 'missing', phone: ''),
      ];
      contacts.linksChanged();
      final names = [for (final e in contacts.entries) e.name];
      expect(names, containsAll(['Hengsl', 'Hengsl (work)', 'Siew']));
      expect(contacts.entries, hasLength(5));
      final siew = contacts.entries.firstWhere((e) => e.name == 'Siew');
      expect(siew.contact, isNull);
      expect(siew.isTrusted, isTrue);
      expect(siew.kind, ContactKind.caregiver);
    });

    test('one contact shared by two caregivers belongs to the one with its '
        'name, else the one linked first', () {
      // Wihher (linked later) was given Hengsl's contact.
      links = [
        _link(
          'carer-2',
          name: 'Wihher',
          contactId: 'son',
        ).copyWith(acceptedAt: DateTime(2026, 11, 22)),
        _link(
          'carer-1',
          name: 'Hengsl',
          contactId: 'son',
        ).copyWith(acceptedAt: DateTime(2026, 11, 1)),
      ];
      contacts.linksChanged();
      final caregivers = [
        for (final e in contacts.entries)
          if (e.isLinked) (e.name, e.link!.caregiverName),
      ];
      expect(caregivers, [('Hengsl', 'Hengsl'), ('Wihher', 'Wihher')]);

      // The contact renamed ("My son"): the one linked first keeps it.
      expect(
        CaregiverLink.ownerOf('son', 'My son', links)!.caregiverName,
        'Hengsl',
      );
      expect(CaregiverLink.ownerOf('nobody', 'Hengsl', links), isNull);
    });

    test('numbers on PulseChat are found; filters and search', () async {
      links = [_link('carer-1', name: 'Hengsl', contactId: 'son')];
      contacts.linksChanged();
      await pumpEventQueue();
      expect(contacts.accountFor('+60135550000')?.name, 'Ah Lian');

      contacts.setFilter(ContactFilter.caregivers);
      expect([for (final e in contacts.visibleEntries) e.name], ['Hengsl']);
      contacts.setFilter(ContactFilter.elderly);
      expect([for (final e in contacts.visibleEntries) e.name], ['Ah Lian']);

      contacts.setFilter(ContactFilter.all);
      // Trusted first, then A–Z on request.
      expect(contacts.visibleEntries.first.name, 'Hengsl');
      contacts.setAlphabetical(true);
      expect(
        [for (final e in contacts.visibleEntries) e.name],
        ['Ah Lian', 'Barber', 'Hengsl'],
      );

      contacts.setQuery('barb');
      expect([for (final e in contacts.visibleEntries) e.name], ['Barber']);
      contacts.setQuery('7778');
      expect([for (final e in contacts.visibleEntries) e.name], ['Barber']);
    });

    test('a removed contact is remembered, so it is not brought back', () {
      expect(repository.knows('elder-1', 'son'), isTrue);
      expect(repository.knows('elder-1', 'nobody'), isFalse);
    });
  });

  group('Adding a contact', () {
    late _FakeDirectory directory;
    late ContactFormViewModel form;

    setUp(() async {
      directory = _FakeDirectory({
        '+60198765432': const DirectoryEntry(
          userId: 'carer-1',
          name: 'Hengsl',
          role: UserRole.caregiver,
        ),
      });
      form = ContactFormViewModel(
        contactRepository: ContactRepository(await createTestDatabase()),
        elderlyUserId: 'elder-1',
        directory: directory,
        checkDelay: Duration.zero,
      );
    });

    tearDown(() => form.dispose());

    test('the number is checked against PulseChat accounts', () async {
      form.phoneChanged('019-876 5432');
      await pumpEventQueue();
      expect(form.phoneCheck, PhoneCheck.onApp);
      expect(form.account?.name, 'Hengsl');

      form.phoneChanged('012-777 8888');
      await pumpEventQueue();
      expect(form.phoneCheck, PhoneCheck.notOnApp);

      // Invalid or made-up numbers are not looked up.
      directory.lookedUp.clear();
      form.phoneChanged('012-222 2222');
      await pumpEventQueue();
      expect(form.phoneCheck, PhoneCheck.none);
      expect(directory.lookedUp, isEmpty);
      expect(form.phoneError, FieldError.unlikelyPhone);

      directory.offline = true;
      form.phoneChanged('012-345 6789');
      await pumpEventQueue();
      expect(form.phoneCheck, PhoneCheck.unknown);
    });

    test('no name to type for a PulseChat number: their account name is used, '
        'unless another is typed', () async {
      form
        ..setRelationship('Son')
        ..phoneChanged('019-876 5432');
      // Before the number is found, a name is still needed.
      expect(form.nameError, isNotNull);
      await pumpEventQueue();
      expect(form.nameFromAccount, isTrue);
      expect(form.nameError, isNull);
      expect(form.isValid, isTrue);
      expect(await form.save(), isTrue);
      expect(form.saved!.name, 'Hengsl');

      // "Use a different name": what is typed is used instead.
      form.name = 'My son';
      expect(form.nameFromAccount, isFalse);
      expect(form.nameError, isNull);
    });

    test('first-time setup: a PulseChat number needs no name; another '
        'number or their own is refused; Save waits for the check', () async {
      final setup = ContactFormViewModel(
        contactRepository: ContactRepository(await createTestDatabase()),
        elderlyUserId: 'elder-1',
        directory: directory,
        isInitialSetup: true,
        // Save is pressed before this check would run by itself.
        checkDelay: const Duration(hours: 1),
      );
      expect(setup.canLookUpNumbers, isTrue);
      setup
        ..setRelationship('Son')
        ..phoneChanged('019-876 5432');
      expect(await setup.save(), isTrue);
      expect(setup.saved!.name, 'Hengsl');

      // Not on PulseChat: refused in setup too (invite them instead).
      final other =
          ContactFormViewModel(
              contactRepository: ContactRepository(await createTestDatabase()),
              elderlyUserId: 'elder-1',
              directory: directory,
              isInitialSetup: true,
              checkDelay: const Duration(hours: 1),
            )
            ..setRelationship('Friend')
            ..phoneChanged('012-777 8888');
      expect(await other.save(), isFalse);
      expect(other.phoneCheck, PhoneCheck.notOnApp);
      other.name = 'Barber';
      expect(await other.save(), isFalse);
      expect(other.refusedBecause, PhoneCheck.notOnApp);

      // Their own number is never a contact.
      final own = ContactFormViewModel(
        contactRepository: ContactRepository(await createTestDatabase()),
        elderlyUserId: 'elder-1',
        directory: directory,
        isInitialSetup: true,
        ownPhone: '+60198765432',
      )..phoneChanged('019-876 5432');
      expect(own.phoneError, FieldError.ownNumber);
      expect(await own.save(), isFalse);
      own.dispose();
      setup.dispose();
      other.dispose();
    });

    test('only people who use PulseChat can be added', () async {
      form
        ..name = 'Barber'
        ..setRelationship('Friend')
        ..phoneChanged('012-777 8888');
      expect(await form.save(), isFalse);
      expect(form.refusedBecause, PhoneCheck.notOnApp);

      directory.offline = true;
      expect(await form.save(), isFalse);
      expect(form.refusedBecause, PhoneCheck.unknown);

      directory.offline = false;
      form
        ..name = 'Hengsl'
        ..phoneChanged('019-876 5432');
      expect(await form.save(), isTrue);
      expect(form.refusedBecause, isNull);
    });

    test(
      'the first emergency contact at setup must use PulseChat too',
      () async {
        final setup =
            ContactFormViewModel(
                contactRepository: ContactRepository(
                  await createTestDatabase(),
                ),
                elderlyUserId: 'elder-1',
                isInitialSetup: true,
                directory: directory,
                checkDelay: Duration.zero,
              )
              ..name = 'Mei Ling'
              ..setRelationship('Daughter')
              ..phoneChanged('012-345 6789');
        expect(setup.mustBeOnApp, isTrue);
        expect(await setup.save(), isFalse);
        expect(setup.refusedBecause, PhoneCheck.notOnApp);
        setup.dispose();
      },
    );
  });
}
