import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';

/// The elderly user's caregiver relationships (UC-04 A10, A11). Without a
/// Firebase project [isAvailable] is `false` and contacts stay phone-only.
class CaregiverLinkViewModel extends ChangeNotifier {
  CaregiverLinkViewModel(this._repository);

  /// `null` in on-device mode.
  final CaregiverLinkRepository? _repository;

  StreamSubscription<List<CaregiverLink>>? _subscription;
  String? _elderlyUserId;
  String _elderlyName = '';
  List<CaregiverLink> _links = const [];
  bool _isBusy = false;

  bool get isAvailable => _repository != null;
  bool get isBusy => _isBusy;
  List<CaregiverLink> get links => _links;

  void attachUser(String? elderlyUserId, {String name = ''}) {
    _elderlyName = name;
    if (elderlyUserId == _elderlyUserId) return;
    _subscription?.cancel();
    _elderlyUserId = elderlyUserId;
    _links = const [];
    notifyListeners();
    final repository = _repository;
    if (elderlyUserId == null || repository == null) return;
    _subscription = repository.watchForElderly(elderlyUserId).listen((links) {
      _links = links;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Caregiver links unavailable: $e'));
  }

  /// The most relevant link for [contact]: pending or accepted first, then
  /// the latest rejected or revoked one.
  CaregiverLink? linkFor(TrustedContact contact) {
    final forContact = _links.where(
      (l) => l.trustedContactId == contact.contactId,
    );
    return forContact.where((l) => l.isPending || l.isAccepted).firstOrNull ??
        forContact.firstOrNull;
  }

  /// Sends an invitation; returns the error, or `null` on success.
  Future<CaregiverLinkError?> invite(
    TrustedContact contact,
    String caregiverEmail,
  ) => _run(
    () => _repository!.invite(
      elderlyUserId: _elderlyUserId!,
      elderlyName: _elderlyName,
      contact: contact,
      caregiverEmail: caregiverEmail,
    ),
  );

  Future<CaregiverLinkError?> revoke(CaregiverLink link) =>
      _run(() => _repository!.revoke(link));

  /// Which alerts an accepted caregiver receives (FR4.10).
  Future<CaregiverLinkError?> setAlertPreferences(
    CaregiverLink link, {
    bool? emergencyAlerts,
    bool? safeZoneAlerts,
  }) => _run(
    () => _repository!.setAlertPreferences(
      link,
      emergencyAlerts: emergencyAlerts,
      safeZoneAlerts: safeZoneAlerts,
    ),
  );

  Future<CaregiverLinkError?> _run(Future<void> Function() action) async {
    if (_repository == null || _elderlyUserId == null) {
      return CaregiverLinkError.unavailable;
    }
    _isBusy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on CaregiverLinkException catch (e) {
      return e.error;
    } catch (e) {
      debugPrint('Caregiver link failed: $e');
      return CaregiverLinkError.unavailable;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
