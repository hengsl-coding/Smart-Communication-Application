import 'package:url_launcher/url_launcher.dart';

/// Opens the device phone dialler pre-filled with a number. The app never
/// places a call automatically; the user confirms it in the dialler.
class DiallerService {
  const DiallerService();

  Future<bool> openDialler(String phoneNumber) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      return await launchUrl(uri);
    } on Exception {
      return false;
    }
  }
}
