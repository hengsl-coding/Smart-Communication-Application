import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/more_info.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('the short line shows; the details open and close', (
    tester,
  ) async {
    await pump(
      tester,
      const MoreInfo(
        summary: 'Tell your family what you are doing.',
        details: 'They will see where you are until you are back.',
      ),
    );
    expect(find.text('Tell your family what you are doing.'), findsOneWidget);
    expect(
      find.text('They will see where you are until you are back.'),
      findsNothing,
    );

    await tester.tap(find.text('Learn more'));
    await tester.pumpAndSettle();
    expect(
      find.text('They will see where you are until you are back.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();
    expect(
      find.text('They will see where you are until you are back.'),
      findsNothing,
    );
    expect(find.text('Tell your family what you are doing.'), findsOneWidget);
  });

  testWidgets('inside a switch row, "Learn more" does not flip the switch', (
    tester,
  ) async {
    var on = false;
    await pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => SwitchListTile(
          title: const Text('Daily check-in'),
          subtitle: const MoreInfo(
            summary: 'A daily "I\'m OK".',
            details: 'If you do not check in, your family is told.',
          ),
          value: on,
          onChanged: (v) => setState(() => on = v),
        ),
      ),
    );
    await tester.tap(find.text('Learn more'));
    await tester.pumpAndSettle();
    expect(find.text('If you do not check in, your family is told.'), findsOne);
    expect(on, isFalse);
    // The row itself still switches.
    await tester.tap(find.text('Daily check-in'));
    await tester.pumpAndSettle();
    expect(on, isTrue);
  });
}
