import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Settings Repository/settings.dart';
import 'package:smart_communication_app/UI_layer/view/Tutorial View/tutorial_view.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Tutorial ViewModel/tutorial_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'test_helpers.dart';

void main() {
  test('the tour is shown once, only to new accounts', () async {
    final tutorial = TutorialViewModel(
      SettingsRepository(await createTestDatabase()),
    );
    expect(tutorial.needsTutorial('old-user'), isFalse);
    expect(tutorial.needsTutorial(null), isFalse);
    await tutorial.markPendingForNewAccount('new-user');
    expect(tutorial.needsTutorial('new-user'), isTrue);
    await tutorial.finish('new-user');
    expect(tutorial.needsTutorial('new-user'), isFalse);
  });

  testWidgets('five steps, then "Start using PulseChat"', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TutorialView(onDone: () => done++),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(find.text('Welcome to PulseChat'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.text('Staying safe'), findsOneWidget);
    // No "Skip" on the last step; "Back" goes back.
    expect(find.text('Skip'), findsNothing);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Just say it'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start using PulseChat'));
    expect(done, 1);
  });
}
