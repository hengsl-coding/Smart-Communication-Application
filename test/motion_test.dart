import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/view/Shared Widgets/motion.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: child),
  ),
);

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Hello'),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('a new item fades in; an old one simply shows', (tester) async {
    await tester.pumpWidget(_app(const Appear(child: Text('Hello'))));
    expect(_opacity(tester), lessThan(0.2));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);

    await tester.pumpWidget(
      _app(const Appear(key: Key('old'), animate: false, child: Text('Hello'))),
    );
    expect(_opacity(tester), 1);
  });

  testWidgets('"Remove animations" on: nothing animates', (tester) async {
    await tester.pumpWidget(
      _app(const Appear(child: Text('Hello')), disableAnimations: true),
    );
    await tester.pump();
    expect(_opacity(tester), 1);
    late BuildContext captured;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            captured = context;
            return const SizedBox();
          },
        ),
        disableAnimations: true,
      ),
    );
    expect(Motion.of(captured, Motion.long), Duration.zero);
  });

  testWidgets('tabs keep their state and the new tab fades in', (tester) async {
    var index = 0;
    late StateSetter setIndex;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            setIndex = setState;
            return FadeIndexedStack(
              index: index,
              children: const [
                TextField(key: Key('typed')),
                Text('Hello'),
              ],
            );
          },
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('typed')), 'kept');
    setIndex(() => index = 1);
    await tester.pump();
    expect(_opacity(tester), lessThan(0.2));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    setIndex(() => index = 0);
    await tester.pumpAndSettle();
    expect(find.text('kept'), findsOneWidget);
  });

  testWidgets('numbers count up to their value', (tester) async {
    await tester.pumpWidget(
      _app(CountUpText(value: 4000, format: (v) => '$v steps')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.widget<Text>(find.byType(Text)).data!;
    expect(midway, isNot('4000 steps'));
    await tester.pumpAndSettle();
    expect(find.text('4000 steps'), findsOneWidget);
  });
}
