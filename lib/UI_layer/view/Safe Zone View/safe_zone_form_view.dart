import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/view_model_factory.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_form_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Smart Reminder View/reminder_text.dart';
import 'safe_zone_text.dart';
import 'location_picker_view.dart';
import 'widgets/location_problem_card.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Opens the Safe-Zone form. Resolves to `true` when it was saved.
Future<bool> openSafeZoneForm(
  BuildContext context, {
  required String elderlyUserId,
  SafeZone? existing,
}) async {
  final dependencies = context.read<ViewModelFactory>();
  final defaultName = context.l10n.safeZoneDefaultName;
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => dependencies.createSafeZoneFormViewModel(
          elderlyUserId: elderlyUserId,
          defaultName: defaultName,
          existing: existing,
        ),
        child: const SafeZoneFormView(),
      ),
    ),
  );
  return saved ?? false;
}

class SafeZoneFormView extends StatefulWidget {
  const SafeZoneFormView({super.key});

  @override
  State<SafeZoneFormView> createState() => _SafeZoneFormViewState();
}

class _SafeZoneFormViewState extends State<SafeZoneFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _showCentreError = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<SafeZoneFormViewModel>().name,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(SafeZoneFormViewModel form) async {
    setState(() => _showCentreError = true);
    if (!_formKey.currentState!.validate() || !form.isValid) return;

    final l10n = context.l10n;
    final safeZone = context.read<SafeZoneViewModel>();
    final zone = await form.save();
    if (zone == null || !mounted) return;
    await safeZone.markSetupOffered();
    await safeZone.setMonitoringEnabled(form.startMonitoring);
    if (!mounted) return;
    showAppSnackBar(context, l10n.safeZoneSaved);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = context.watch<SafeZoneFormViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final centre = form.capturedCentre;
    final centreError = _showCentreError ? form.centreError : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          form.isEditing ? l10n.editSafeZoneButton : l10n.setUpSafeZoneButton,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              FeatureBanner(
                colors: AppTheme.safeZone,
                icon: Icons.add_location_alt_rounded,
                text: l10n.safeZoneFormIntro,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.safeZoneNameLabel,
                  prefixIcon: const Icon(Icons.home_rounded),
                ),
                textCapitalization: TextCapitalization.words,
                onChanged: (v) => form.name = v,
                validator: (_) => form.nameError?.message(l10n),
              ),
              FormSection(
                title: l10n.safeZoneCentreLabel,
                icon: Icons.my_location_rounded,
                children: [
                  Row(
                    children: [
                      Icon(
                        form.hasCentre ? Icons.check_circle : Icons.location_on,
                        color: form.hasCentre ? AppTheme.safeGreen : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          form.centreLabel != null
                              ? l10n.centreChosen(form.centreLabel!)
                              : centre != null
                              ? l10n.centreSetAt(
                                  ReminderText.time(context, centre.timestamp),
                                  centre.accuracyMetres.round(),
                                )
                              : form.hasCentre
                              ? l10n.centreAlreadySet
                              : l10n.centreNotSet,
                          style: textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: form.isLocating ? null : form.useCurrentLocation,
                    icon: form.isLocating
                        ? const SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(l10n.useCurrentLocationButton),
                  ),
                  const SizedBox(height: 8),
                  // Or set it up from anywhere: by address or on the map.
                  OutlinedButton.icon(
                    onPressed: form.isLocating
                        ? null
                        : () async {
                            final place = await openLocationPicker(
                              context,
                              radiusMetres: form.radiusMetres,
                              initial: centre == null
                                  ? null
                                  : FoundPlace(
                                      latitude: centre.latitude,
                                      longitude: centre.longitude,
                                      label:
                                          form.centreLabel ??
                                          '${centre.latitude.toStringAsFixed(5)}, '
                                              '${centre.longitude.toStringAsFixed(5)}',
                                    ),
                            );
                            if (place != null) {
                              form.chooseCentre(
                                place.latitude,
                                place.longitude,
                                place.label,
                              );
                            }
                          },
                    icon: const Icon(Icons.search_rounded),
                    label: Text(l10n.placeChooseButton),
                  ),
                  if (form.locationProblem != null) ...[
                    const SizedBox(height: 8),
                    LocationProblemCard(
                      problem: form.locationProblem!,
                      onResolve: form.useCurrentLocation,
                    ),
                  ],
                  if (centreError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      centreError.message(l10n),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
              FormSection(
                title: l10n.safeZoneRadiusLabel,
                icon: Icons.straighten_rounded,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final metres in SafeZoneFormViewModel.radiusOptions)
                        ChoiceChip(
                          label: Text(
                            SafeZoneText.distance(metres),
                            style: const TextStyle(fontSize: 18),
                          ),
                          selected: form.radiusMetres == metres,
                          onSelected: (_) => form.setRadius(metres),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.startMonitoringSwitch),
                    subtitle: Text(l10n.monitoringOnShort),
                    value: form.startMonitoring,
                    onChanged: form.setStartMonitoring,
                  ),
                ],
              ),
              FormActions(
                saveLabel: l10n.saveButton,
                cancelLabel: l10n.cancelButton,
                isSaving: form.isSaving,
                onSave: () => _save(form),
                onCancel: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
