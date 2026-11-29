import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Check Request Repository/check_request.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/repository/Check Request Repository/check_request.dart';

/// "Are you OK?" from a caregiver, answered with one big button:
/// - caregiver: [ask] on a linked person's card, and [requestFor] shows
///   whether and how they answered;
/// - elderly user: [pending] questions on the home screen, with a
///   notification and a spoken prompt when one arrives; "I'm OK" also
///   counts as the daily check-in ([onOk]), "I need help" starts an SOS
///   ([onNeedHelp]).
///
/// Needs Firebase; without it nothing is shown.
class CheckRequestViewModel extends ChangeNotifier {
  CheckRequestViewModel(
    this._repository, {
    required this._strings,
    this._notifications,
    this._speak,
    this._onOk,
    this._onNeedHelp,
    this._isLinked,
    this._clock = DateTime.now,
  });

  /// Whether the elderly user's link is still accepted (a question from a
  /// caregiver who was unlinked is not shown).
  final bool Function(String linkId)? _isLinked;

  /// `null` in on-device mode.
  final CheckRequestRepository? _repository;
  final AppLocalizations Function() _strings;
  final NotificationService? _notifications;
  final void Function(String text)? _speak;
  final Future<void> Function()? _onOk;
  final Future<void> Function()? _onNeedHelp;
  final DateTime Function() _clock;

  StreamSubscription<List<CheckRequest>>? _subscription;
  String? _userId;
  bool _isElderly = false;
  Map<String, CheckRequest> _requests = const {};
  Set<String>? _announced;

  bool get isAvailable => _repository != null;

  /// Elderly user: questions not answered yet, newest first.
  List<CheckRequest> get pending => _isElderly
      ? (_requests.values
            .where((r) => !r.isAnswered && (_isLinked?.call(r.linkId) ?? true))
            .toList()
          ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt)))
      : const [];

  /// Caregiver: the latest question to the person of [linkId].
  CheckRequest? requestFor(String linkId) => _requests[linkId];

  void attachUser(String? userId, {required bool isElderly}) {
    if (userId == _userId && isElderly == _isElderly) return;
    _subscription?.cancel();
    _subscription = null;
    _userId = userId;
    _isElderly = isElderly;
    _requests = const {};
    _announced = null;
    notifyListeners();
    final repository = _repository;
    if (userId == null || repository == null) return;
    _subscription =
        (isElderly
                ? repository.watchForElderly(userId)
                : repository.watchForCaregiver(userId))
            .listen(
              _onRequests,
              onError: (Object e) => debugPrint('Check requests: $e'),
            );
  }

  void _onRequests(List<CheckRequest> requests) {
    _requests = {for (final r in requests) r.linkId: r};
    notifyListeners();
    if (!_isElderly) return;
    String keyOf(CheckRequest r) =>
        '${r.linkId}/${r.requestedAt.toIso8601String()}';
    final keys = {for (final r in requests) keyOf(r)};
    final announced = _announced;
    _announced = {...?announced, ...keys};
    // The first snapshot is history: only questions asked from now on.
    if (announced == null) return;
    for (final request in pending) {
      if (announced.contains(keyOf(request))) continue;
      unawaited(_announce(request));
    }
  }

  Future<void> _announce(CheckRequest request) async {
    final l10n = _strings();
    _speak?.call(l10n.checkRequestSpoken(request.caregiverName));
    try {
      await _notifications?.showSafetyAlert(
        id: NotificationService.checkRequestId,
        title: l10n.checkRequestTitle(request.caregiverName),
        body: l10n.checkRequestBody,
      );
    } catch (e) {
      debugPrint('Check request notification failed: $e');
    }
  }

  /// Caregiver: asks the person of [link] "Are you OK?".
  Future<bool> ask(CaregiverLink link) async {
    final repository = _repository;
    if (repository == null) return false;
    try {
      await repository.ask(link, _clock());
      return true;
    } catch (e) {
      debugPrint('Check request not sent: $e');
      return false;
    }
  }

  /// Elderly user: answers [request]. "I need help" starts the SOS at
  /// once, on this phone: it never waits for the network, and a failing
  /// notification or caregiver write cannot stop it.
  Future<void> answer(CheckRequest request, CheckAnswer answer) async {
    final help = answer == CheckAnswer.help ? _onNeedHelp?.call() : null;
    final repository = _repository;
    unawaited(_cancelNotification());
    if (repository != null) {
      unawaited(_send(repository, request, answer));
    }
    if (help != null) {
      await help;
    } else {
      await _onOk?.call();
    }
  }

  Future<void> _cancelNotification() async {
    try {
      await _notifications?.cancel(NotificationService.checkRequestId);
    } catch (e) {
      debugPrint('Check request notification not cleared: $e');
    }
  }

  Future<void> _send(
    CheckRequestRepository repository,
    CheckRequest request,
    CheckAnswer answer,
  ) async {
    try {
      final sent = await repository.answer(request, answer, _clock());
      if (!sent) debugPrint('Check answer not sent: a newer question');
    } catch (e) {
      debugPrint('Check answer not sent: $e');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
