import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Medical Card Repository/medical_card.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/repository/Medical Card Repository/medical_card.dart';

/// The signed-in elderly user's emergency medical card: edited in
/// Settings, shown from the SOS screen, and summed up on the lock screen
/// during an emergency ([lockScreenSummary]).
class MedicalCardViewModel extends ChangeNotifier {
  MedicalCardViewModel(
    this._repository, {
    required this._reminderMedicines,
    this._clock = DateTime.now,
  });

  final MedicalCardRepository _repository;

  /// Titles of the user's active medication reminders.
  final List<String> Function() _reminderMedicines;
  final DateTime Function() _clock;

  String? _userId;
  MedicalCard _card = const MedicalCard();

  MedicalCard get card => _card;

  /// Medicines from the user's medication reminders, to fill in.
  List<String> get reminderMedicines => _reminderMedicines();

  /// The medicines to show: those typed on the card, otherwise those of
  /// the medication reminders.
  String get medicines => _card.medicines.trim().isNotEmpty
      ? _card.medicines.trim()
      : reminderMedicines.join(', ');

  bool get hasInformation => !_card.isEmpty || reminderMedicines.isNotEmpty;

  void attachUser(String? elderlyUserId) {
    if (elderlyUserId == _userId) return;
    _userId = elderlyUserId;
    _card = elderlyUserId == null
        ? const MedicalCard()
        : _repository.cardFor(elderlyUserId);
    notifyListeners();
  }

  Future<void> save(MedicalCard card) async {
    final userId = _userId;
    if (userId == null) return;
    final saved = MedicalCard(
      bloodType: card.bloodType,
      allergies: card.allergies,
      conditions: card.conditions,
      medicines: card.medicines,
      notes: card.notes,
      updatedAt: _clock(),
    );
    await _repository.save(userId, saved);
    // Someone else signed in while it was saving: theirs is not replaced.
    if (_userId != userId) return;
    _card = saved;
    notifyListeners();
  }

  /// A few short lines for the lock screen, or `''` when nothing is known.
  String lockScreenSummary(AppLocalizations l10n) => [
    if (_card.bloodType.isNotEmpty) l10n.medicalBloodTypeLine(_card.bloodType),
    if (_card.allergies.trim().isNotEmpty)
      l10n.medicalAllergiesLine(_card.allergies.trim()),
    if (_card.conditions.trim().isNotEmpty)
      l10n.medicalConditionsLine(_card.conditions.trim()),
    if (medicines.isNotEmpty) l10n.medicalMedicinesLine(medicines),
    if (_card.notes.trim().isNotEmpty) _card.notes.trim(),
  ].join('\n');
}
