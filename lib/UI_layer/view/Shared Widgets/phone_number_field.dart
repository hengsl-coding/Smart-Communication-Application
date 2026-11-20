import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    _national.text = _NationalFormatter.format(country, national);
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
    final chosen = await showModalBottomSheet<PhoneCountry>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _CountrySheet(selected: _country),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _country = chosen;
      _national.text = _NationalFormatter.format(chosen, _national.text);
    });
    _compose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // As in chat apps: the country code in front, the number grouped as it
    // is typed (12-345 6789, no leading 0), an example while empty, and a
    // tick with the full number once it is a valid one.
    final full = PhoneNumber.normalise(widget.controller.text);
    final typed = _national.text.trim().isNotEmpty;
    final example = _country.example.isEmpty
        ? null
        : PhoneNumber.formatNational(_country, _country.example);
    return TextFormField(
      controller: _national,
      keyboardType: TextInputType.phone,
      inputFormatters: [_NationalFormatter(() => _country)],
      onChanged: (_) => setState(_compose),
      validator: widget.validator == null
          ? null
          : (_) => widget.validator!(widget.controller.text),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: example,
        helperText: typed && full != null
            ? '\u2713 ${PhoneNumber.display(full)}'
            : null,
        helperStyle: const TextStyle(
          color: AppTheme.safeGreen,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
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

/// Keeps the number part tidy while it is typed or pasted: digits only,
/// no leading 0 when the country drops it (012… becomes 12…), grouped as
/// written in that country (12-345 6789, 9123 4567). A full international number pasted with "+" is
/// kept as it is.
class _NationalFormatter extends TextInputFormatter {
  _NationalFormatter(this._country);

  final PhoneCountry Function() _country;

  static String format(PhoneCountry country, String text) {
    final trimmed = text.trim();
    if (trimmed.startsWith('+')) return trimmed;
    var digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (country.trunkZero) digits = digits.replaceFirst(RegExp('^0+'), '');
    return PhoneNumber.formatNational(country, digits);
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = format(_country(), newValue.text);
    if (text == newValue.text) return newValue;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The country list, with a search box (name, code or calling code).
class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.selected});

  final PhoneCountry selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = _query.trim().toLowerCase().replaceAll('+', '');
    final shown = [
      for (final country in PhoneNumber.countries)
        if (q.isEmpty ||
            country.name.toLowerCase().contains(q) ||
            country.isoCode.toLowerCase() == q ||
            country.dialCode.startsWith(q))
          country,
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: l10n.phoneCountrySearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final country in shown)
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
                        selected: country == widget.selected,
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
  }
}
