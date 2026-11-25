import 'package:flutter/material.dart';

/// Shows a large, readable confirmation or error message.
///
/// [atTop] shows it near the top of the screen instead, for when the part
/// the message is about sits at the bottom and would be covered.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  bool atTop = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final height = MediaQuery.sizeOf(context).height;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? scheme.error : null,
        behavior: atTop ? SnackBarBehavior.floating : null,
        margin: atTop
            ? EdgeInsets.fromLTRB(16, 0, 16, (height - 160).clamp(16, height))
            : null,
      ),
    );
}
