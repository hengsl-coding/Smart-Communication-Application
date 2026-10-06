import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/app.dart';
import 'package:smart_communication_app/core/storage/local_store.dart';
import 'package:smart_communication_app/features/auth/data/local_auth_repository.dart';
import 'package:smart_communication_app/features/contacts/data/local_contact_repository.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      SmartCommunicationApp(
        store: store,
        authRepository: LocalAuthRepository(store),
        contactRepository: LocalContactRepository(store),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('new elderly user: language → register → safety setup → home', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ah Kow');
    await tester.enterText(fields.at(1), '75');
    await tester.enterText(fields.at(2), 'ahkow@example.com');
    await tester.enterText(fields.at(3), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Safety setup'), findsOneWidget);
    await tester.tap(find.text('Add emergency contact'));
    await tester.pumpAndSettle();

    final contactFields = find.byType(TextFormField);
    await tester.enterText(contactFields.at(0), 'Mei Ling');
    await tester.tap(find.text('Daughter'));
    await tester.enterText(contactFields.at(2), '012-345 6789');
    await tester.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Ah Kow'), findsOneWidget);
    expect(find.text('Call Mei Ling'), findsOneWidget);
  });

  testWidgets('switching to Bahasa Melayu translates the UI', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Bahasa Melayu'));
    await tester.pumpAndSettle();

    expect(find.text('Log masuk'), findsWidgets);
    expect(find.text('Pengguna baharu? Daftar akaun'), findsOneWidget);
  });
}
