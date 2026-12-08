import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/view_model_factory.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Safe Zone ViewModel/location_picker_viewmodel.dart';
import '../Home View/widgets/alert_location_map.dart';
import 'widgets/location_problem_card.dart';

export '../../viewmodel/Safe Zone ViewModel/location_picker_viewmodel.dart'
    show FoundPlace;

/// Opens the place chooser; resolves to the chosen place, or `null`.
/// [radiusMetres] draws the safe area around it.
Future<FoundPlace?> openLocationPicker(
  BuildContext context, {
  required int radiusMetres,
  FoundPlace? initial,
}) {
  final dependencies = context.read<ViewModelFactory>();
  return Navigator.of(context).push<FoundPlace>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ChangeNotifierProvider(
        create: (_) => dependencies.createLocationPickerViewModel(initial),
        child: LocationPickerView(radiusMetres: radiusMetres),
      ),
    ),
  );
}

/// Where is the safe place? Search its address, or tap the map, or use
/// where the phone is now; the safe area is drawn around the pin.
class LocationPickerView extends StatefulWidget {
  const LocationPickerView({super.key, required this.radiusMetres});

  final int radiusMetres;

  @override
  State<LocationPickerView> createState() => _LocationPickerViewState();
}

class _LocationPickerViewState extends State<LocationPickerView> {
  final _search = TextEditingController();
  final _map = MapController();
  bool _mapReady = false;
  FoundPlace? _shown;

  /// Kuala Lumpur, before anything is chosen.
  static const _start = LatLng(3.1390, 101.6869);

  @override
  void dispose() {
    _search.dispose();
    _map.dispose();
    super.dispose();
  }

  /// A place found by search (or the current location) is brought into
  /// view; a tap on the map leaves the map where it is.
  void _follow(FoundPlace? place, {required bool fromTap}) {
    if (place == null || identical(place, _shown)) return;
    final moved =
        _shown?.latitude != place.latitude ||
        _shown?.longitude != place.longitude;
    _shown = place;
    if (!moved || fromTap || !_mapReady) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _map.move(LatLng(place.latitude, place.longitude), 16);
      }
    });
  }

  bool _tapped = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final picker = context.watch<LocationPickerViewModel>();
    final chosen = picker.chosen;
    _follow(chosen, fromTap: _tapped);
    _tapped = false;
    final point = chosen == null
        ? null
        : LatLng(chosen.latitude, chosen.longitude);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pickerTitle)),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 8)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    chosen == null ? Icons.place_outlined : Icons.place_rounded,
                    color: chosen == null
                        ? AppTheme.mutedText
                        : AppTheme.tealDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        chosen?.label ?? l10n.pickerNothingYet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: chosen == null
                              ? AppTheme.mutedText
                              : AppTheme.navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                ),
                onPressed: chosen == null
                    ? null
                    : () => Navigator.pop(context, chosen),
                icon: const Icon(Icons.check_rounded, size: 28),
                label: Text(l10n.pickerUse),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search by address or place name.
          if (picker.canSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: picker.search,
                style: const TextStyle(fontSize: 18),
                decoration: InputDecoration(
                  labelText: l10n.pickerSearchLabel,
                  hintText: l10n.pickerSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: picker.isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        )
                      : IconButton(
                          tooltip: l10n.pickerSearchButton,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          onPressed: () => picker.search(_search.text),
                        ),
                ),
              ),
            ),
          if (picker.nothingFound)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Text(
                l10n.pickerNothingFound,
                style: const TextStyle(color: AppTheme.sosRed, fontSize: 15),
              ),
            ),
          if (picker.results.length > 1)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final place in picker.results)
                    Padding(
                      padding: const EdgeInsets.only(right: 8, top: 6),
                      child: ChoiceChip(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            place.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        selected: identical(place, chosen),
                        onSelected: (_) => picker.choose(place),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.touch_app_rounded,
                  size: 20,
                  color: AppTheme.mutedText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.pickerTapHint,
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: point ?? _start,
                    initialZoom: point == null ? 12 : 16,
                    onMapReady: () => _mapReady = true,
                    onTap: (_, latLng) {
                      _tapped = true;
                      picker.chooseOnMap(latLng.latitude, latLng.longitude);
                    },
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    if (AlertLocationMap.showTiles)
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'my.edu.tarumt.smart_communication_app',
                      )
                    else
                      const ColoredBox(color: AppTheme.surface),
                    if (point != null) ...[
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: point,
                            radius: widget.radiusMetres.toDouble(),
                            useRadiusInMeter: true,
                            color: AppTheme.teal.withValues(alpha: 0.18),
                            borderColor: AppTheme.tealDark,
                            borderStrokeWidth: 3,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 48,
                            height: 48,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: AppTheme.sosRed,
                              size: 48,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '© OpenStreetMap',
                      style: TextStyle(color: AppTheme.navy, fontSize: 11),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: FloatingActionButton.extended(
                    heroTag: null,
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.navy,
                    onPressed: picker.isLocating
                        ? null
                        : picker.useCurrentLocation,
                    icon: picker.isLocating
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : const Icon(Icons.my_location_rounded),
                    label: Text(l10n.pickerHere),
                  ),
                ),
              ],
            ),
          ),
          if (picker.problem case final problem?)
            Padding(
              padding: const EdgeInsets.all(12),
              child: LocationProblemCard(
                problem: problem,
                onResolve: picker.useCurrentLocation,
              ),
            ),
        ],
      ),
    );
  }
}
