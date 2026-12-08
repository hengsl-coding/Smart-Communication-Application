import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../Shared Widgets/dialog_controllers.dart';
import '../Shared Widgets/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Health ViewModel/health_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/more_info.dart';

Future<void> openHealthView(NavigatorState navigator) =>
    navigator.push(MaterialPageRoute<void>(builder: (_) => const HealthView()));

String healthTypeLabel(AppLocalizations l10n, HealthType type) =>
    switch (type) {
      HealthType.bloodPressure => l10n.healthBloodPressure,
      HealthType.bloodSugar => l10n.healthBloodSugar,
      HealthType.heartRate => l10n.healthHeartRate,
      HealthType.weight => l10n.healthWeight,
      HealthType.bloodOxygen => l10n.healthBloodOxygen,
    };

String healthUnit(HealthType type) => switch (type) {
  HealthType.bloodPressure => 'mmHg',
  HealthType.bloodSugar => 'mmol/L',
  HealthType.heartRate => '/min',
  HealthType.weight => 'kg',
  HealthType.bloodOxygen => '%',
};

IconData healthIcon(HealthType type) => switch (type) {
  HealthType.bloodPressure => Icons.monitor_heart_rounded,
  HealthType.bloodSugar => Icons.water_drop_rounded,
  HealthType.heartRate => Icons.favorite_rounded,
  HealthType.weight => Icons.monitor_weight_rounded,
  HealthType.bloodOxygen => Icons.air_rounded,
};

/// The colour and words for a reading's [HealthFlag].
(Color, String?) healthFlagLook(AppLocalizations l10n, HealthFlag flag) =>
    switch (flag) {
      HealthFlag.normal => (AppTheme.safeGreen, null),
      HealthFlag.low => (AppTheme.orangeDark, l10n.healthFlagLow),
      HealthFlag.high => (AppTheme.orangeDark, l10n.healthFlagHigh),
      HealthFlag.urgent => (AppTheme.sosRed, l10n.healthFlagUrgent),
    };

/// Health readings: one card per kind with the latest value, a short trend
/// line and a warning when it is out of the usual range; "Add" opens a
/// simple form.
class HealthView extends StatelessWidget {
  const HealthView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            MoreInfo(
              summary: l10n.healthIntroShort,
              details: l10n.healthIntro,
              summaryStyle: const TextStyle(fontSize: 17),
            ),
            for (final type in HealthType.values) HealthReadingCard(type: type),
          ],
        ),
      ),
    );
  }
}

/// One kind of reading with its latest value, trend and an Add button.
class HealthReadingCard extends StatelessWidget {
  const HealthReadingCard({super.key, required this.type});

  final HealthType type;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = context.watch<HealthViewModel>();
    final latest = health.latest(type);
    final trend = health.trend(type);
    final (colour, flagText) = latest == null
        ? (AppTheme.navy, null)
        : healthFlagLook(l10n, latest.flag);
    final when = latest == null
        ? null
        : DateFormat.MMMd(Localizations.localeOf(context).languageCode)
              .add_jm()
              .format(latest.measuredAt);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(healthIcon(type), color: AppTheme.navy, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    healthTypeLabel(l10n, type),
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: AppTheme.navy,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => _add(context, health),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.healthAddButton),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (latest == null)
              Text(
                l10n.healthNone,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 17),
              )
            else ...[
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: latest.display,
                      style: TextStyle(
                        color: colour,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: '  ${healthUnit(type)} · $when',
                      style: const TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              if (flagText != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    flagText,
                    style: TextStyle(
                      color: colour,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (trend.length >= 2) ...[
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: SizedBox(
                    height: 48,
                    child: CustomPaint(
                      painter: _TrendPainter([
                        for (final r in trend) r.value,
                      ], colour),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, HealthViewModel health) async {
    final l10n = context.l10n;
    final first = TextEditingController();
    final second = TextEditingController();
    final isBp = type == HealthType.bloodPressure;
    final saved = await showDialogWithControllers<bool>(
      context: context,
      controllers: [first, second],
      builder: (dialogContext) => AlertDialog(
        title: Text(healthTypeLabel(l10n, type)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: first,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: isBp ? l10n.healthSystolic : healthUnit(type),
              ),
            ),
            if (isBp) ...[
              const SizedBox(height: 12),
              TextField(
                controller: second,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l10n.healthDiastolic),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
    final value = double.tryParse(first.text.trim());
    final value2 = double.tryParse(second.text.trim());
    if (saved != true || value == null || (isBp && value2 == null)) return;
    final reading = await health.add(type, value, value2: value2);
    if (reading == null || !context.mounted) return;
    final (_, flagText) = healthFlagLook(l10n, reading.flag);
    showAppSnackBar(
      context,
      flagText ?? l10n.healthSaved,
      isError: reading.flag != HealthFlag.normal,
    );
  }
}

/// A small line through the values, oldest on the left.
class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.colour);

  final List<double> values;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final span = (high - low).abs() < 0.001 ? 1.0 : high - low;
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - (v - low) / span * (size.height - 8) - 4;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = colour);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values || old.colour != colour;
}
