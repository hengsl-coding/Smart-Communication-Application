import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/app_theme.dart';

void main() {
  /// The colour an icon is drawn in (its glyph's text colour).
  Color? iconColour(WidgetTester tester, IconData icon) {
    final glyph = tester.widget<RichText>(
      find.descendant(of: find.byIcon(icon), matching: find.byType(RichText)),
    );
    return glyph.text.style?.color;
  }

  for (final highContrast in [false, true]) {
    testWidgets('a chosen chip keeps a dark icon '
        '(${highContrast ? 'high contrast' : 'normal'})', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(highContrast: highContrast),
          home: Scaffold(
            body: Wrap(
              children: [
                ChoiceChip(
                  avatar: const Icon(Icons.elderly_rounded),
                  label: const Text('Elderly'),
                  selected: true,
                  showCheckmark: false,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.groups_rounded),
                  label: const Text('All'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      for (final icon in [Icons.elderly_rounded, Icons.groups_rounded]) {
        final colour = iconColour(tester, icon);
        expect(colour, isNotNull);
        expect(colour, isNot(Colors.white), reason: '$icon');
        expect(colour!.computeLuminance(), lessThan(0.2), reason: '$icon');
      }
    });
  }
}
