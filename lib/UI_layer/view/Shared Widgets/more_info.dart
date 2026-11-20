import 'package:flutter/material.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import 'motion.dart';

/// The details behind a short explanation, one tap away: "Learn more"
/// opens them smoothly, "Show less" closes them. Keeps screens short for
/// older readers without hiding anything.
class MoreInfo extends StatefulWidget {
  const MoreInfo({super.key, required this.details, this.colour});

  final String details;
  final Color? colour;

  @override
  State<MoreInfo> createState() => _MoreInfoState();
}

class _MoreInfoState extends State<MoreInfo> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colour = widget.colour ?? AppTheme.tealDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: Motion.of(context, Motion.short),
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    widget.details,
                    style: const TextStyle(fontSize: 16, height: 1.35),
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
