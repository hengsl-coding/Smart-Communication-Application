import 'package:flutter/material.dart';

import '../../../app_theme.dart';

/// Shared look of the chat screens (family chat and AI Assistant), so they
/// feel like one familiar chat app.
abstract final class ChatStyle {
  /// The soft beige behind the messages.
  static const Color background = Color(0xFFEFEAE2);
}

/// The day (Today, Yesterday, a weekday or a date) above its messages.
class ChatDayChip extends StatelessWidget {
  const ChatDayChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Semantics(
          header: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x14000000), blurRadius: 2),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.navy,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
