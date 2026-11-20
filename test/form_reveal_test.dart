import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/form_reveal.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

void main() {
  testWidgets('a missing field is scrolled to and gets the cursor', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: 'Ah Kow');
    final phone = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
              children: [
                TextFormField(
                  controller: name,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                // Far down the page.
                const SizedBox(height: 2000),
                TextFormField(
                  key: const Key('phone'),
                  controller: phone,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
    // The missing field is far below, off screen.
    expect(find.byKey(const Key('phone')).hitTestable(), findsNothing);
    final context = tester.element(find.byType(SingleChildScrollView));
    final valid = validateAndReveal(context, formKey);
    await tester.pumpAndSettle();

    expect(valid, isFalse);
    expect(find.byKey(const Key('phone')).hitTestable(), findsOneWidget);
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('phone')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.focusNode.hasFocus, isTrue);
    expect(
      find.text('Please fill in or correct the highlighted part first.'),
      findsOneWidget,
    );

    phone.text = '012-345 6789';
    expect(validateAndReveal(context, formKey), isTrue);
  });
}
