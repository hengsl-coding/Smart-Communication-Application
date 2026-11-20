import 'dart:async';

import 'package:flutter/services.dart';

/// Short vibrations that confirm a press, as older users are often unsure
/// a tap registered. Phones without a vibration motor simply do nothing.
abstract final class Haptics {
  /// A choice: a tab, a chip, a face.
  static void select() => unawaited(HapticFeedback.selectionClick());

  /// A confirmation: "I'm OK", Taken, Yes, Save, Send.
  static void confirm() => unawaited(HapticFeedback.mediumImpact());

  /// Something important started: an SOS.
  static void alarm() => unawaited(HapticFeedback.heavyImpact());

  /// A gentle tick, e.g. while the SOS button is being held.
  static void tick() => unawaited(HapticFeedback.lightImpact());
}
