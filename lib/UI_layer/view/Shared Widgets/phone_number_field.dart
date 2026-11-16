import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../l10n/l10n_extensions.dart';

/// A phone number with its country: a "🇲🇾 +60 ▾" button (Malaysia first)
/// and the number as people write it at home ("012-345 6789").
///
/// [controller] holds the full international text ("+60 12-345 6789", or
/// empty), so forms read and validate it as before; text put into it (a
/// saved number, a picked contact) is split back into country and number.
class PhoneNumberField extends StatefulWidget {
  const PhoneNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;

  /// Checks the full international text.
  final String? Function(String value)? validator;
  final ValueChanged<String>? onChanged;

  @override
  State<PhoneNumberField> createState() => _PhoneNumberFieldState();
}

class _PhoneNumberFieldState extends State<PhoneNumberField> {
  final _national = TextEditingController();
  PhoneCountry _country = PhoneNumber.malaysia;

  /// The text this field last wrote into [PhoneNumberField.controller].
  String _written = '';

  @override
  void initState() {
    super.initState();
    _readExternal();
    widget.controller.addListener(_onExternalChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onExternalChange);
    _national.dispose();
    super.dispose();
  }

  void _readExternal() {
    final (country, national) = PhoneNumber.split(widget.controller.text);
    _country = country;
    _national.text = national;
    _written = widget.controller.text;
  }

  void _onExternalChange() {
    if (widget.controller.text == _written) return;
    setState(_readExternal);
  }

  void _compose() {
    final composed = PhoneNumber.compose(_country, _national.text);
    _written = composed;
    widget.controller.text = composed;
    widget.onChanged?.call(composed);
  }

  Future<void> _chooseCountry() async {
    final l10n = context.l10n;
    final chosen = await showModalBottomSheet<PhoneCountry>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.phoneCountryTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final country in PhoneNumber.countries)
                      ListTile(
                        minTileHeight: 60,
                        leading: Text(
                          country.flag,
                          style: const TextStyle(fontSize: 28),
                        ),
                        title: Text(
                          country.name,
                          style: const TextStyle(fontSize: 18),
                        ),
                        trailing: Text(
                          '+${country.dialCode}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                        selected: country == _country,
                        onTap: () => Navigator.pop(context, country),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() => _country = chosen);
    _compose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: _national,
      keyboardType: TextInputType.phone,
      onChanged: (_) => _compose(),
      validator: widget.validator == null
          ? null
          : (_) => widget.validator!(widget.controller.text),
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Semantics(
          button: true,
          label: l10n.phoneCountryButton(_country.name, _country.dialCode),
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            onTap: _chooseCountry,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_country.flag, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 6),
                  Text(
                    '+${_country.dialCode}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down_rounded),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
