import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_theme.dart';

/// A large box for an emailed 6-digit code: digits only, spaced out so
/// each one is easy to check, and filled in by the keyboard's suggestion
/// when the phone offers the code from the email.
class CodeField extends StatelessWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.onCompleted,
    this.autofocus = false,
  });

  static const int length = 6;

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;

  /// Called when the sixth digit is typed.
  final ValueChanged<String>? onCompleted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      textAlign: TextAlign.center,
      maxLength: length,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(length),
      ],
      style: const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: 14,
        color: AppTheme.navy,
      ),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        prefixIcon: const Icon(Icons.pin_rounded),
      ),
      validator: validator,
      onChanged: (value) {
        if (value.length == length) onCompleted?.call(value);
      },
    );
  }
}
