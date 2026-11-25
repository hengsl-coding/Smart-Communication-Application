import 'package:flutter/material.dart';

import '../../../l10n/l10n_extensions.dart';
import 'app_snack_bar.dart';

/// Checks every field of [formKey]'s form. When one is missing or wrong,
/// the page scrolls to the first one on screen (top to bottom), puts the
/// cursor in it and says what to do, so nobody has to hunt for the red
/// text. Returns whether everything is filled in correctly.
///
/// [extra] are other parts that must be done too (e.g. an "I agree" box):
/// the context of each one not done yet.
bool validateAndReveal(
  BuildContext context,
  GlobalKey<FormState> formKey, {
  List<BuildContext> extra = const [],
}) {
  final form = formKey.currentState;
  if (form == null) return true;
  final invalid = form.validateGranularly();
  final targets = <BuildContext>[
    for (final field in invalid) field.context,
    ...extra,
  ].where((c) => c.mounted).toList();
  if (targets.isEmpty) return true;

  double top(BuildContext c) {
    final box = c.findRenderObject();
    if (box is RenderBox && box.attached) {
      return box.localToGlobal(Offset.zero).dy;
    }
    return double.infinity;
  }

  targets.sort((a, b) => top(a).compareTo(top(b)));
  final first = targets.first;
  Scrollable.ensureVisible(
    first,
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    alignment: 0.2,
  ).then((_) {
    if (!first.mounted) return;
    _focusInside(first);
    // A field left at the bottom (the end of the page) would be covered by
    // the message, so the message goes to the top instead.
    if (context.mounted) {
      final screen = MediaQuery.sizeOf(context).height;
      final box = first.findRenderObject();
      final bottom = box is RenderBox && box.attached
          ? box.localToGlobal(Offset(0, box.size.height)).dy
          : 0.0;
      showAppSnackBar(
        context,
        context.l10n.formFixHighlighted,
        isError: true,
        atTop: bottom > screen * 0.7,
      );
    }
  });
  return false;
}

/// Puts the cursor in the first text box inside [context], if any.
void _focusInside(BuildContext context) {
  FocusNode? node;
  void visit(Element element) {
    if (node != null) return;
    final widget = element.widget;
    if (widget is EditableText) {
      node = widget.focusNode;
      return;
    }
    element.visitChildElements(visit);
  }

  (context as Element).visitChildElements(visit);
  node?.requestFocus();
}
