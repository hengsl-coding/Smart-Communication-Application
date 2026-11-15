import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact.dart';
import 'package:smart_communication_app/Data_layer/service/Picker Service/picker.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// "Choose from phone contacts" (Chapter 2, Table 2.2.5.1: Android Contact
/// Picker): one person is picked in the phone's Contacts app; only their
/// name and number fill the form, and the relationship stays for the user.
void main() {
  late ContactRepository repository;
  late FakeContactPickerExternal picker;

  setUp(() async {
    repository = ContactRepository(await createTestDatabase());
    picker = FakeContactPickerExternal();
  });

  ContactFormViewModel form() => ContactFormViewModel(
    contactRepository: repository,
    elderlyUserId: 'elder-1',
    pickers: PickerService(contacts: picker),
  );

  test('fills the name and number; the contact can then be saved', () async {
    final viewModel = form();
    expect(viewModel.canPickFromPhone, isTrue);
    expect(await viewModel.pickFromPhone(), ContactPickResult.filled);
    expect(viewModel.name, 'Tan Siew Lan');
    expect(viewModel.phone, '+60 12-987 6543');
    expect(viewModel.relationship, isEmpty);

    viewModel.setRelationship('Friend');
    expect(await viewModel.save(), isTrue);
    final saved = (await repository.getActiveContacts('elder-1')).single;
    expect(saved.name, 'Tan Siew Lan');
    expect(saved.phoneNumber, '+60129876543');
  });

  test('cancelling or a failing picker leaves the form unchanged', () async {
    final viewModel = form()
      ..name = 'Typed'
      ..phone = '0123456789';
    picker.next = null;
    expect(await viewModel.pickFromPhone(), ContactPickResult.cancelled);
    picker.fail = true;
    expect(await viewModel.pickFromPhone(), ContactPickResult.failed);
    expect(viewModel.name, 'Typed');
    expect(viewModel.phone, '0123456789');
  });

  test('without a picker the option is not offered', () {
    final viewModel = ContactFormViewModel(
      contactRepository: repository,
      elderlyUserId: 'elder-1',
    );
    expect(viewModel.canPickFromPhone, isFalse);
  });
}
