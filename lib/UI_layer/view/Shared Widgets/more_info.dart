import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import 'motion.dart';

/// The details behind a short explanation, one tap away: "Learn more"
/// opens them smoothly, "Show less" closes them. Keeps screens short for
/// older readers without hiding anything.
///
/// [summary] is a short line always shown above (optional); [textColour]
/// and [colour] suit it to a dark background.
class MoreInfo extends StatefulWidget {
  const MoreInfo({
    super.key,
    required this.details,
    this.summary,
    this.colour,
    this.textColour,
    this.summaryStyle,
  });

  final String details;
  final String? summary;

  /// The "Learn more" button's colour.
  final Color? colour;

  /// The summary's and details' colour.
  final Color? textColour;

  /// How the summary looks (16 px by default).
  final TextStyle? summaryStyle;

  @override
  State<MoreInfo> createState() => _MoreInfoState();
}

class _MoreInfoState extends State<MoreInfo> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colour = widget.colour ?? AppTheme.tealDark;
    final textColour = widget.textColour;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.summary case final summary?)
          Text(
            summary,
            style:
                widget.summaryStyle ??
                TextStyle(fontSize: 16, height: 1.35, color: textColour),
          ),
        AnimatedSize(
          duration: Motion.of(context, Motion.short),
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    widget.details,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      color: textColour,
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: colour,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(48, 48),
          ),
          onPressed: () => setState(() => _open = !_open),
          icon: AnimatedRotation(
            turns: _open ? 0.5 : 0,
            duration: Motion.of(context, Motion.short),
            child: const Icon(Icons.expand_more_rounded),
          ),
          label: Text(_open ? l10n.showLess : l10n.learnMore),
        ),
      ],
    );
  }
}
