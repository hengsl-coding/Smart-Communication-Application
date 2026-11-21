import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'package:smart_communication_app/UI_layer/view/Safe Zone View/widgets/safe_zone_map.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

void main() {
  testWidgets('away at another safe place: everything fits on a small phone', (
    tester,
  ) async {
    // A 360 dp wide phone at 130% text.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var checks = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SafeZoneMap(
                // Home, and the clinic about 1.9 km south where the user is.
                centreLatitude: 3.1700,
                centreLongitude: 101.7000,
                radiusMetres: 200,
                radiusLabel: '200 m',
                latitude: 3.1530,
                longitude: 101.7000,
                outside: false,
                extraPlaces: const [
                  SafePlace(
                    placeId: 'p1',
                    name: 'Klinik Kesihatan Setapak',
                    latitude: 3.1528,
                    longitude: 101.7002,
                    radiusMetres: 200,
                  ),
                ],
                statusLabel: 'Inside Klinik Kesihatan Setapak',
                statusColour: Colors.green,
                statusIcon: Icons.home,
                onCheck: () => checks++,
                semanticLabel: 'You are inside Klinik Kesihatan Setapak',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No overflow stripes (the old map credit overflowed by 36 pixels).
    expect(tester.takeException(), isNull);
    expect(find.text('Inside Klinik Kesihatan Setapak'), findsOneWidget);
    expect(find.text('200 m'), findsOneWidget);
    expect(find.text('© OpenStreetMap'), findsOneWidget);

    // Show everything, and check now.
    await tester.tap(find.byTooltip('Show everything on the map'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Check now'));
    expect(checks, 1);
  });
}
