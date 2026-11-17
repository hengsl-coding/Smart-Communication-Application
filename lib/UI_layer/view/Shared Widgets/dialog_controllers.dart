import 'package:flutter/material.dart';

/// Shows a dialog whose text fields use [controllers] and disposes them
/// once the dialog is really gone.
///
/// `showDialog` returns as soon as the dialog is popped, while it is still
/// animating closed with its text fields attached. Disposing the
/// controllers at that moment fails ("_dependents.isEmpty"), so they are
/// disposed with the dialog's own widgets instead. Their text can still be
/// read right after this returns.
Future<T?> showDialogWithControllers<T>({
  required BuildContext context,
  required List<TextEditingController> controllers,
  required WidgetBuilder builder,
}) => showDialog<T>(
  context: context,
  builder: (dialogContext) => _DisposeWithDialog(
    controllers: controllers,
    child: builder(dialogContext),
  ),
);

class _DisposeWithDialog extends StatefulWidget {
  const _DisposeWithDialog({required this.controllers, required this.child});

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<_DisposeWithDialog> createState() => _DisposeWithDialogState();
}

class _DisposeWithDialogState extends State<_DisposeWithDialog> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
