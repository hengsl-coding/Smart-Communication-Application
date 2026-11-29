import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Check Request Repository/check_request.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';

export '../../../Data_layer/repository/Check Request Repository/check_request.dart';

/// Whether the caregiver got the elderly user's answer.
enum CheckAnswerDelivery { sending, sent, failed }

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
    this._loadAnnounced,
    this._saveAnnounced,
    this._linksReady,
    this._clock = DateTime.now,
  });

  /// Whether the caregiver links have loaded, so a question not pending
  /// can safely have its notification cleared.
  final bool Function()? _linksReady;

  /// Questions and links have both loaded once since sign-in.
  bool _requestsLoaded = false;

  /// The questions already announced (spoken and notified), kept across
  /// restarts so each is announced once, also one that arrived while the
  /// app was closed.
  final Set<String> Function(String userId)? _loadAnnounced;
  final Future<void> Function(String userId, Set<String> keys)? _saveAnnounced;

  /// Delivery of each answered question's answer, by [_keyOf].
  final Map<String, CheckAnswerDelivery> _delivery = {};
  final Map<String, CheckAnswer> _answers = {};

  static String _keyOf(CheckRequest r) =>
      '${r.linkId}/${r.requestedAt.toIso8601String()}';

  /// Elderly user: whether the answer to [request] reached the caregiver
  /// (`null` before it is answered).
  CheckAnswerDelivery? deliveryOf(CheckRequest request) =>
      _delivery[_keyOf(request)];

  /// Sends the answer to [request] again (after it failed).
  Future<void> retry(CheckRequest request) async {
    final answer = _answers[_keyOf(request)];
    final repository = _repository;
    if (answer == null || repository == null) return;
    await _send(repository, request, answer);
  }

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
    _notified.clear();
    _requestsLoaded = false;
    _delivery.clear();
    _answers.clear();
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
    _requestsLoaded = true;
    notifyListeners();
    _update();
  }

  /// The caregiver links changed (e.g. they finished loading after the
  /// questions, or one was unlinked): questions are announced or cleared
  /// again.
  void linksChanged() {
    if (!_isElderly || _userId == null) return;
    notifyListeners();
    _update();
  }

  /// Links whose question has a notification showing on this phone.
  final Set<String> _notified = {};

  /// Announces new pending questions once, and clears the notification of
  /// any question no longer pending (answered elsewhere, removed, or its
  /// caregiver unlinked).
  void _update() {
    final userId = _userId;
    if (!_isElderly || userId == null) return;
    var announced = _announced;
    if (announced == null) {
      announced = _announced = {...?_loadAnnounced?.call(userId)};
      // Notifications Android may still show from before the app was last
      // closed: each announced question's caregiver.
      _notified.addAll(announced.map((k) => k.split('/').first));
    }
    final open = {for (final r in pending) r.linkId};
    // Cleared only once the questions and the links have loaded, so a
    // valid question's notification is never cleared while loading.
    if (_requestsLoaded && (_linksReady?.call() ?? true)) {
      for (final linkId in _notified.difference(open)) {
        unawaited(_cancelNotificationFor(linkId));
      }
      _notified.retainAll(open);
    }
    final requests = _requests.values;
    // Every question not yet answered and not yet announced, including
    // one that arrived while the app was closed: announced once.
    var changed = false;
    for (final request in pending) {
      if (!announced.add(_keyOf(request))) continue;
      changed = true;
      _notified.add(request.linkId);
      unawaited(_announce(request));
    }
    // Only the questions still stored are remembered.
    final keys = {for (final r in requests) _keyOf(r)};
    final before = announced.length;
    announced.retainAll(keys);
    if (changed || announced.length != before) {
      unawaited(_saveAnnounced?.call(userId, {...announced}));
    }
  }

  Future<void> _announce(CheckRequest request) async {
    final l10n = _strings();
    _speak?.call(l10n.checkRequestSpoken(request.caregiverName));
    try {
      await _notifications?.showSafetyAlert(
        id: NotificationService.checkRequestIdFor(request.linkId),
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
    unawaited(_cancelNotification(request));
    _answers[_keyOf(request)] = answer;
    if (repository != null) {
      unawaited(_send(repository, request, answer));
    }
    if (help != null) {
      await help;
    } else {
      await _onOk?.call();
    }
  }

  /// Clears only the notification of [request]'s caregiver.
  Future<void> _cancelNotification(CheckRequest request) =>
      _cancelNotificationFor(request.linkId);

  Future<void> _cancelNotificationFor(String linkId) async {
    _notified.remove(linkId);
    try {
      await _notifications?.cancel(
        NotificationService.checkRequestIdFor(linkId),
      );
    } catch (e) {
      debugPrint('Check request notification not cleared: $e');
    }
  }

  Future<void> _send(
    CheckRequestRepository repository,
    CheckRequest request,
    CheckAnswer answer,
  ) async {
    final key = _keyOf(request);
    _delivery[key] = CheckAnswerDelivery.sending;
    notifyListeners();
    try {
      final sent = await repository.answer(request, answer, _clock());
      if (sent) {
        _delivery[key] = CheckAnswerDelivery.sent;
      } else {
        // A newer question took its place (shown as its own card).
        debugPrint('Check answer not sent: a newer question');
        _delivery.remove(key);
      }
    } catch (e) {
      debugPrint('Check answer not sent: $e');
      _delivery[key] = CheckAnswerDelivery.failed;
    }
    if (_userId != null) notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
