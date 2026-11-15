import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import 'package:smart_communication_app/Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import 'package:smart_communication_app/UI_layer/view/Home View/widgets/alert_location_map.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

/// Kuala Lumpur city centre and a point [metresNorth] of it.
const _lat = 3.1390;
const _lng = 101.6869;
double _north(double metres) => _lat + metres / 111320;

AlertDelivery _alert({
  required SafetyEventType type,
  double metresNorth = 800,
  bool withZone = true,
}) {
  final at = DateTime(2030, 1, 1, 9);
  return AlertDelivery(
    eventId: 'e1',
    caregiverLinkId: 'l1',
    caregiverUserId: 'c1',
    caregiverName: 'Mei Ling',
    elderlyUserId: 'u1',
    elderlyName: 'Ah Kow',
    eventType: type,
    triggeredAt: at,
    latitude: _north(metresNorth),
    longitude: _lng,
    zoneLatitude: withZone ? _lat : null,
    zoneLongitude: withZone ? _lng : null,
    zoneRadiusMetres: withZone ? 150 : null,
    deliveryStatus: DeliveryStatus.pending,
    createdAt: at,
    updatedAt: at,
  );
}

Future<void> _pump(WidgetTester tester, AlertDelivery alert) =>
    tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListView(children: [AlertLocationMap(alert: alert)]),
        ),
      ),
    );

void main() {
  test('distances read easily', () {
    expect(AlertLocationMap.formatDistance(647), '650 m');
    expect(AlertLocationMap.formatDistance(1234), '1.2 km');
  });

  test('the zone is saved with the alert and read back', () {
    final alert = _alert(type: SafetyEventType.safeZoneExit);
    final copy = AlertDelivery.fromMap(alert.toMap());
    expect(copy.hasZone, isTrue);
    expect(copy.zoneRadiusMetres, 150);
    expect(copy.zoneLatitude, _lat);
    // Alerts without a zone (SOS, falls) store no zone fields.
    final sos = _alert(type: SafetyEventType.manualEmergency, withZone: false);
    expect(sos.toMap().containsKey('zoneRadiusMetres'), isFalse);
    expect(AlertDelivery.fromMap(sos.toMap()).hasZone, isFalse);
  });

  testWidgets('a Safe-Zone exit shows the zone and how far outside', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _alert(type: SafetyEventType.safeZoneExit));
    await tester.pump();

    expect(find.text('Where Ah Kow was'), findsOneWidget);
    // 800 m from the centre, 150 m radius → about 650 m outside.
    expect(find.text('About 650 m outside the Safe Zone'), findsOneWidget);
    expect(find.text('Safe Zone'), findsOneWidget);
    expect(find.text('Centre (home)'), findsOneWidget);
    expect(
      find.text('OpenStreetMap contributors', findRichText: true),
      findsOneWidget,
    );
    // TalkBack hears the summary instead of the map's pins and tiles.
    expect(
      find.bySemanticsLabel(
        'Where Ah Kow was. About 650 m outside the Safe Zone',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('an SOS alert shows only where they were', (tester) async {
    await _pump(
      tester,
      _alert(type: SafetyEventType.manualEmergency, withZone: false),
    );
    await tester.pump();

    expect(find.text('Where Ah Kow was'), findsOneWidget);
    expect(find.textContaining('outside the Safe Zone'), findsNothing);
    expect(find.text('Centre (home)'), findsNothing);
  });
}
