import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_communication_app/Data_layer/repository/Safe Zone Repository/safe_zone.dart';
import 'package:smart_communication_app/Data_layer/service/Location Service/location.dart';
import 'package:smart_communication_app/Data_layer/service/Place Search Service/place_search.dart';
import 'package:smart_communication_app/External_services/Geocoder/geocoder.dart';
import 'package:smart_communication_app/UI_layer/view/Safe Zone View/location_picker_view.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Safe Zone ViewModel/location_picker_viewmodel.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_form_viewmodel.dart';
import 'package:smart_communication_app/l10n/app_localizations.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// The phone's geocoder, answering from a small address book.
class _FakeGeocoder extends GeocoderExternal {
  final List<String> asked = [];
  bool broken = false;

  static const _places = {
    'klinik kesihatan setapak, malaysia': [
      (latitude: 3.2010, longitude: 101.7150),
    ],
    'jalan ipoh, malaysia': [
      (latitude: 3.1700, longitude: 101.6900),
      (latitude: 3.1800, longitude: 101.6850),
    ],
  };

  @override
  Future<List<({double latitude, double longitude})>> find(
    String address,
  ) async {
    asked.add(address);
    if (broken) throw Exception('no geocoder');
    return _places[address.toLowerCase()] ?? const [];
  }

  @override
  Future<String?> describe(double latitude, double longitude) async {
    if (broken) throw Exception('no geocoder');
    if (latitude == 3.2010) return 'Klinik Kesihatan Setapak, Kuala Lumpur';
    if (latitude == 3.1700) return 'Jalan Ipoh, Kuala Lumpur';
    if (latitude == 3.1800) return 'Jalan Ipoh, Sentul';
    return null;
  }
}

void main() {
  group('Finding a place by its address', () {
    test('searched in Malaysia first, with a readable address', () async {
      final geocoder = _FakeGeocoder();
      final places = PlaceSearchService(geocoder);

      final clinic = await places.search('Klinik Kesihatan Setapak');
      expect(clinic.single.latitude, 3.2010);
      expect(clinic.single.label, 'Klinik Kesihatan Setapak, Kuala Lumpur');
      expect(geocoder.asked.first, 'Klinik Kesihatan Setapak, Malaysia');

      final road = await places.search('Jalan Ipoh');
      expect(road.map((p) => p.label), [
        'Jalan Ipoh, Kuala Lumpur',
        'Jalan Ipoh, Sentul',
      ]);

      expect(await places.search('Atlantis'), isEmpty);
      expect(await places.search('ab'), isEmpty, reason: 'too short');
    });

    test('no geocoder or offline: nothing found, no crash', () async {
      final geocoder = _FakeGeocoder()..broken = true;
      final places = PlaceSearchService(geocoder);
      expect(await places.search('Jalan Ipoh'), isEmpty);
      expect(await places.describe(3.17, 101.69), isNull);
      expect(PlaceSearchService(null).isAvailable, isFalse);
    });
  });

  group('Choosing a place', () {
    late LocationPickerViewModel picker;

    setUp(() {
      picker = LocationPickerViewModel(
        places: PlaceSearchService(_FakeGeocoder()),
        locationService: LocationService(
          FakeLocationExternal()..current = readingNear(metresNorth: 50),
        ),
      );
    });

    tearDown(() => picker.dispose());

    test('a search chooses the best match; others can be picked', () async {
      await picker.search('Jalan Ipoh');
      expect(picker.chosen!.label, 'Jalan Ipoh, Kuala Lumpur');
      expect(picker.results, hasLength(2));
      picker.choose(picker.results.last);
      expect(picker.chosen!.label, 'Jalan Ipoh, Sentul');

      await picker.search('Atlantis');
      expect(picker.nothingFound, isTrue);
      expect(picker.chosen!.label, 'Jalan Ipoh, Sentul', reason: 'kept');
    });

    test('a tap on the map, then its address; or where I am', () async {
      await picker.chooseOnMap(3.2010, 101.7150);
      expect(picker.chosen!.label, 'Klinik Kesihatan Setapak, Kuala Lumpur');
      // No address known: the coordinates.
      await picker.chooseOnMap(3.0, 101.0);
      expect(picker.chosen!.label, '3.00000, 101.00000');

      await picker.useCurrentLocation();
      expect(picker.problem, isNull);
      expect(picker.chosen!.latitude, closeTo(3.1390 + 50 / 111320, 1e-6));
    });
  });

  test('the zone centre and other places can be set from anywhere', () async {
    final db = await createTestDatabase();
    final zones = SafeZoneRepository(db);
    final form = SafeZoneFormViewModel(
      safeZoneRepository: zones,
      locationService: LocationService(FakeLocationExternal()),
      elderlyUserId: 'elder-1',
      defaultName: 'Home',
    );
    expect(form.hasCentre, isFalse);
    form.chooseCentre(3.1700, 101.6900, 'Jalan Ipoh, Kuala Lumpur');
    expect(form.hasCentre, isTrue);
    expect(form.centreLabel, 'Jalan Ipoh, Kuala Lumpur');
    final zone = (await form.save())!;
    expect(zone.centreLatitude, 3.1700);
    expect(zone.centreLongitude, 101.6900);
    expect(zone.name, 'Home');
    expect(zone.extraPlaces, isEmpty);
  });

  testWidgets('search, see the place on the map, and use it', (tester) async {
    final picker = LocationPickerViewModel(
      places: PlaceSearchService(_FakeGeocoder()),
      locationService: LocationService(FakeLocationExternal()),
    );
    FoundPlace? result;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<FoundPlace>(
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: picker,
                      child: const LocationPickerView(radiusMetres: 200),
                    ),
                  ),
                );
              },
              child: const Text('pick'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();
    expect(find.text('Where is this place?'), findsOneWidget);
    expect(find.text('No place chosen yet'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Klinik Kesihatan Setapak');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Klinik Kesihatan Setapak, Kuala Lumpur'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Use this place'));
    await tester.pumpAndSettle();
    expect(result!.latitude, 3.2010);
    expect(result!.label, 'Klinik Kesihatan Setapak, Kuala Lumpur');
  });
}
