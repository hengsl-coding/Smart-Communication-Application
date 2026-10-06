import 'package:url_launcher/url_launcher.dart';

/// Gateway to the device phone dialler (url_launcher `tel:` intent).
class PhoneDiallerExternal {
  const PhoneDiallerExternal();

  /// Opens the dialler pre-filled with [phoneNumber]. Returns `false` when no
  /// dialler is available (e.g. a tablet or emulator without telephony).
  Future<bool> launchDialler(String phoneNumber) async {
    try {
      return await launchUrl(Uri(scheme: 'tel', path: phoneNumber));
    } on Exception {
      return false;
    }
  }
}
