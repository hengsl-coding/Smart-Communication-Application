import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/dialog_controllers.dart';

void main() {
  testWidgets('a dialog\'s text can be read after it closes, and its '
      'controllers are disposed only once it has finished closing', (
    tester,
  ) async {
    final name = TextEditingController();
    String? read;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final ok = await showDialogWithControllers<bool>(
                context: context,
                controllers: [name],
                builder: (dialogContext) => AlertDialog(
                  content: TextField(controller: name),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
              if (ok == true) read = name.text;
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Clinic');
    await tester.tap(find.text('Save'));
    // Through the whole closing animation: no "_dependents.isEmpty".
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(read, 'Clinic');
    // Disposed with the dialog.
    expect(() => name.addListener(() {}), throwsFlutterError);
  });
}
