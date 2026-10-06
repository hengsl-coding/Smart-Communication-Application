import 'package:flutter/material.dart';

import '../../../viewmodel/Safe Zone ViewModel/safe_zone_problem.dart';
import '../safe_zone_text.dart';

/// Explains a location problem (permission, GPS off, poor accuracy) with
/// one button that fixes it (UC-02 A1, E1).
class LocationProblemCard extends StatelessWidget {
  const LocationProblemCard({
    super.key,
    required this.problem,
    required this.onResolve,
  });

  final SafeZoneProblem problem;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.location_disabled, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    SafeZoneText.problem(context, problem),
                    style: TextStyle(
                      color: scheme.onErrorContainer,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onResolve,
              child: Text(SafeZoneText.problemAction(context, problem)),
            ),
          ],
        ),
      ),
    );
  }
}
