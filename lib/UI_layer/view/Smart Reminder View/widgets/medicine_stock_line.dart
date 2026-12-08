import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../Shared Widgets/dialog_controllers.dart';
import '../../Shared Widgets/app_theme.dart';
import '../../../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../viewmodel/Medicine Stock ViewModel/medicine_stock_viewmodel.dart';

/// Under a medication reminder: tablets left and about how many days they
/// last (orange when running low), or a button to start counting.
class MedicineStockLine extends StatelessWidget {
  const MedicineStockLine({super.key, required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stock = context.watch<MedicineStockViewModel>();
    final current = stock.stockOf(reminder.reminderId);
    if (current == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _edit(context, stock, null),
          icon: const Icon(Icons.medication_liquid_rounded),
          label: Text(l10n.medicineTrackButton),
        ),
      );
    }
    final days = stock.daysLeft(reminder);
    final low = stock.isLow(reminder);
    final colour = low ? AppTheme.orangeDark : AppTheme.navy;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: low ? AppTheme.orange.withValues(alpha: 0.12) : AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: () => _edit(context, stock, current),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.medication_liquid_rounded, color: colour),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    [
                      l10n.medicineLeft(current.left),
                      if (days != null) l10n.medicineDaysLeft(days),
                      if (low) l10n.medicineRefillSoon,
                    ].join(' · '),
                    style: TextStyle(
                      color: colour,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(Icons.edit_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    MedicineStockViewModel stock,
    MedicineStock? current,
  ) async {
    final l10n = context.l10n;
    final left = TextEditingController(text: current?.left.toString() ?? '');
    final perDose = TextEditingController(
      text: (current?.perDose ?? 1).toString(),
    );
    final result = await showDialogWithControllers<String>(
      context: context,
      controllers: [left, perDose],
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.medicineStockTitle(reminder.title)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: left,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l10n.medicineLeftLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: perDose,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l10n.medicinePerDoseLabel),
            ),
          ],
        ),
        actions: [
          if (current != null)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'stop'),
              child: Text(l10n.medicineStopTracking),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
    // Read now: the controllers go with the dialog.
    final count = int.tryParse(left.text.trim());
    final each = int.tryParse(perDose.text.trim()) ?? 1;
    if (result == 'stop') {
      await stock.stopTracking(reminder);
    } else if (result == 'save' && count != null) {
      await stock.setStock(reminder, left: count, perDose: each);
    }
  }
}
