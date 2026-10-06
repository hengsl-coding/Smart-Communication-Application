import '../../../External_services/Phone Dialler/pd.dart';

/// Opens the device dialler for a trusted contact. The app never places a
/// call automatically; the elderly user confirms it in the dialler.
class DiallerService {
  final PhoneDiallerExternal phoneDiallerExternal;

  const DiallerService(this.phoneDiallerExternal);

  Future<bool> openDialler(String phoneNumber) =>
      phoneDiallerExternal.launchDialler(phoneNumber);
}
