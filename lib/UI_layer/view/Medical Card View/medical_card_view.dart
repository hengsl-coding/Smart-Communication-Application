import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Medical Card ViewModel/medical_card_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';

Future<void> openMedicalCardView(NavigatorState navigator) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => const MedicalCardView()),
);

/// The emergency medical card in large print, for paramedics or a doctor
/// (also opened from the SOS screen). Edit opens [MedicalCardEditView].
class MedicalCardView extends StatelessWidget {
  const MedicalCardView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final medical = context.watch<MedicalCardViewModel>();
    final card = medical.card;
    final rows = <(IconData, String, String)>[
      (Icons.bloodtype_rounded, l10n.medicalBloodType, card.bloodType),
      (Icons.warning_amber_rounded, l10n.medicalAllergies, card.allergies),
      (Icons.monitor_heart_rounded, l10n.medicalConditions, card.conditions),
      (Icons.medication_rounded, l10n.medicalMedicines, medical.medicines),
      (Icons.sticky_note_2_rounded, l10n.medicalNotes, card.notes),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.medicalCardTitle),
        actions: [
          IconButton(
            tooltip: l10n.medicalEditButton,
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MedicalCardEditView(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // For paramedics, in both languages.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.sosRed,
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.medical_information_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'MEDICAL INFORMATION\nMAKLUMAT PERUBATAN',
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!medical.hasInformation) ...[
              Text(
                l10n.medicalEmpty,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MedicalCardEditView(),
                  ),
                ),
                icon: const Icon(Icons.edit_rounded),
                label: Text(l10n.medicalEditButton),
              ),
            ] else
              for (final (icon, label, value) in rows)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: AppTheme.sosRed, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  color: AppTheme.mutedText,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                value.trim().isEmpty
                                    ? l10n.medicalNotGiven
                                    : value.trim(),
                                style: TextStyle(
                                  color: value.trim().isEmpty
                                      ? AppTheme.mutedText
                                      : AppTheme.navy,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Editing the medical card. Medicines can be filled in from the user's
/// medication reminders.
class MedicalCardEditView extends StatefulWidget {
  const MedicalCardEditView({super.key});

  @override
  State<MedicalCardEditView> createState() => _MedicalCardEditViewState();
}

class _MedicalCardEditViewState extends State<MedicalCardEditView> {
  late final MedicalCard _card = context.read<MedicalCardViewModel>().card;
  late String _bloodType = _card.bloodType;
  late final _allergies = TextEditingController(text: _card.allergies);
  late final _conditions = TextEditingController(text: _card.conditions);
  late final _medicines = TextEditingController(text: _card.medicines);
  late final _notes = TextEditingController(text: _card.notes);

  @override
  void dispose() {
    _allergies.dispose();
    _conditions.dispose();
    _medicines.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    await context.read<MedicalCardViewModel>().save(
      MedicalCard(
        bloodType: _bloodType,
        allergies: _allergies.text,
        conditions: _conditions.text,
        medicines: _medicines.text,
        notes: _notes.text,
      ),
    );
    if (!mounted) return;
    showAppSnackBar(context, l10n.medicalSaved);
    Navigator.of(context).pop();
  }

  Widget _field(TextEditingController controller, String label, String hint) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TextField(
          controller: controller,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fromReminders = context
        .watch<MedicalCardViewModel>()
        .reminderMedicines;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.medicalEditTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l10n.medicalEditIntro, style: const TextStyle(fontSize: 17)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _bloodType,
              decoration: InputDecoration(labelText: l10n.medicalBloodType),
              items: [
                DropdownMenuItem(value: '', child: Text(l10n.medicalNotKnown)),
                for (final type in MedicalCard.bloodTypes)
                  DropdownMenuItem(value: type, child: Text(type)),
              ],
              onChanged: (value) => setState(() => _bloodType = value ?? ''),
            ),
            _field(
              _allergies,
              l10n.medicalAllergies,
              l10n.medicalAllergiesHint,
            ),
            _field(
              _conditions,
              l10n.medicalConditions,
              l10n.medicalConditionsHint,
            ),
            _field(
              _medicines,
              l10n.medicalMedicines,
              l10n.medicalMedicinesHint,
            ),
            if (fromReminders.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(
                    () => _medicines.text = fromReminders.join(', '),
                  ),
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: Text(
                    l10n.medicalUseReminders(fromReminders.join(', ')),
                  ),
                ),
              ),
            _field(_notes, l10n.medicalNotes, l10n.medicalNotesHint),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
  }
}
