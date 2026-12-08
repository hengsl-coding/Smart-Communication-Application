import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link.dart';
import '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
import '../../../Data_layer/repository/Message Repository/message.dart';
import '../../../Data_layer/service/Notification Service/notification.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

export '../../../Data_layer/repository/Caregiver Link Repository/caregiver_link_model.dart';
export '../../../Data_layer/repository/Message Repository/message.dart';

/// One conversation in the Messages list.
class Conversation {
  const Conversation({
    required this.link,
    required this.otherName,
    this.otherUserId = '',
    required this.unread,
    this.lastIncoming,
  });

  final CaregiverLink link;
  final String otherName;

  /// The other person's user id (for their profile photo).
  final String otherUserId;
  final int unread;
  final ChatMessage? lastIncoming;
}

/// The signed-in user's conversations with the people they are linked to
/// (accepted caregiver links) and their unread counts. Each accepted link's
/// conversation is watched while signed in; a new message is read aloud
/// when automatic reading is on (READ_MESSAGE) and shown as a notification
/// while the app is in the background.
///
/// Only available with Firebase; both people need an account.
class MessagingViewModel extends ChangeNotifier {
  MessagingViewModel({
    required this._messages,
    required this._links,
    required this._voice,
    required this._notifications,
    required this._strings,
    required this._isAppInForeground,
  }) {
    _tapSubscription = _notifications.taps.listen(_onNotificationTap);
  }

  /// Payload of a message notification: which conversation it is for.
  static String payloadFor(String linkId) => 'message:$linkId';

  late final StreamSubscription<NotificationTap> _tapSubscription;

  /// A conversation the user asked to open by tapping its notification.
  Conversation? _openRequest;

  /// Returns (once) the conversation to open after a notification tap.
  Conversation? takeOpenRequest() {
    final request = _openRequest;
    _openRequest = null;
    return request;
  }

  void _onNotificationTap(NotificationTap tap) {
    final payload = tap.payload;
    if (payload == null || !payload.startsWith('message:')) return;
    final linkId = payload.substring('message:'.length);
    final conversation = conversations
        .where((c) => c.link.linkId == linkId)
        .firstOrNull;
    if (conversation == null) return;
    _openRequest = conversation;
    notifyListeners();
  }

  final MessageRepository? _messages;
  final CaregiverLinkRepository? _links;
  final VoiceAssistanceViewModel _voice;
  final NotificationService _notifications;
  final AppLocalizations Function() _strings;
  final bool Function() _isAppInForeground;

  StreamSubscription<List<CaregiverLink>>? _linkSubscription;

  /// An elderly user's friends (other elderly users), chatted with too.
  StreamSubscription<List<CaregiverLink>>? _friendSubscription;
  List<CaregiverLink> _caregiverLinks = const [];
  List<CaregiverLink> _friendLinks = const [];

  /// One listener per accepted link's conversation (a user has few links).
  final Map<String, StreamSubscription<List<ChatMessage>>> _conversationSubs =
      {};

  /// Messages received, per link.
  final Map<String, List<ChatMessage>> _incoming = {};

  /// Message ids already known per link; a link's first snapshot is its
  /// history and is not announced.
  final Map<String, Set<String>> _seen = {};
  String? _userId;
  String _userName = '';
  List<CaregiverLink> _accepted = const [];

  /// The conversation on screen, whose new messages are not announced.
  String? _openLinkId;

  /// The conversation on screen, if any.
  String? get openLinkId => _openLinkId;

  bool get isAvailable => _messages != null && _links != null;
  String? get userId => _userId;
  String get userName => _userName;
  MessageRepository? get repository => _messages;

  List<Conversation> get conversations => [
    for (final link in _accepted)
      Conversation(
        link: link,
        otherName: _otherName(link),
        otherUserId: link.otherUserId(_userId ?? ''),
        unread: (_incoming[link.linkId] ?? const [])
            .where((m) => !m.isRead)
            .length,
        lastIncoming: _incoming[link.linkId]?.lastOrNull,
      ),
  ];

  int get unreadCount => conversations.fold(0, (sum, c) => sum + c.unread);

  /// The messages received in [linkId]'s conversation, oldest first.
  List<ChatMessage> receivedIn(String linkId) =>
      List.unmodifiable(_incoming[linkId] ?? const []);

  /// Each genuinely new received message (never history), as it arrives;
  /// the automatic scam watch listens to it.
  Stream<ChatMessage> get newMessages => _newMessages.stream;
  final _newMessages = StreamController<ChatMessage>.broadcast();

  String _otherName(CaregiverLink link) => link.otherName(_userId ?? '');

  void attachUser(String? userId, {bool isElderly = false, String name = ''}) {
    if (userId == _userId) return;
    _linkSubscription?.cancel();
    _friendSubscription?.cancel();
    _friendSubscription = null;
    _stopConversations();
    _userId = userId;
    _userName = name;
    _accepted = const [];
    _caregiverLinks = const [];
    _friendLinks = const [];
    notifyListeners();
    final links = _links;
    if (userId == null || links == null || _messages == null) return;
    _linkSubscription =
        (isElderly
                ? links.watchForElderly(userId)
                : links.watchForCaregiver(userId))
            .listen(
              (all) {
                _caregiverLinks = all;
                _onLinks();
              },
              onError: (Object e) {
                debugPrint('Links unavailable: $e');
              },
            );
    if (isElderly) {
      _friendSubscription = links.watchFriends(userId).listen((all) {
        _friendLinks = all;
        _onLinks();
      }, onError: (Object e) => debugPrint('Friends unavailable: $e'));
    }
  }

  void _onLinks() {
    _accepted = [
      ..._caregiverLinks,
      ..._friendLinks,
    ].where((l) => l.isAccepted).toList();
    final ids = {for (final l in _accepted) l.linkId};
    for (final id in _conversationSubs.keys.toList()) {
      if (!ids.contains(id)) {
        _conversationSubs.remove(id)?.cancel();
        _incoming.remove(id);
        _seen.remove(id);
      }
    }
    for (final id in ids) {
      _conversationSubs[id] ??= _messages!
          .watchConversation(id)
          .listen(
            (messages) => _onConversation(id, messages),
            onError: (Object e) =>
                debugPrint('Conversation $id unavailable: $e'),
          );
    }
    notifyListeners();
  }

  void _stopConversations() {
    for (final subscription in _conversationSubs.values) {
      subscription.cancel();
    }
    _conversationSubs.clear();
    _incoming.clear();
    _seen.clear();
  }

  /// Sends [text] to everyone the user is linked to (e.g. "notify my
  /// caregiver" from the scam warning). Returns how many received it.
  Future<int> sendToAll(String text) async {
    final messages = _messages;
    final userId = _userId;
    if (messages == null || userId == null) return 0;
    var sent = 0;
    for (final link in _accepted) {
      try {
        await messages.send(
          link,
          senderUserId: userId,
          senderName: _userName,
          text: text,
        );
        sent++;
      } on MessageException catch (e) {
        debugPrint('Could not notify ${link.linkId}: $e');
      }
    }
    return sent;
  }

  /// The names of the people the user can message (voice SEND_MESSAGE).
  List<String> get recipientNames => [
    for (final link in _accepted) _otherName(link),
  ];

  /// The [recipientNames] who are friends (other elderly users), not
  /// caregivers.
  List<String> get friendNames => [
    for (final link in _accepted)
      if (link.isFriend) _otherName(link),
  ];

  /// Sends [text] to the linked person named [name]; `false` when there
  /// is no such person or it could not be sent.
  Future<bool> sendTo(String name, String text) async {
    final messages = _messages;
    final userId = _userId;
    final link = _accepted.where((l) => _otherName(l) == name).firstOrNull;
    if (messages == null || userId == null || link == null) return false;
    try {
      await messages.send(
        link,
        senderUserId: userId,
        senderName: _userName,
        text: text,
      );
      return true;
    } on MessageException catch (e) {
      debugPrint('Could not message ${link.linkId}: $e');
      return false;
    }
  }

  /// Tells the ViewModel which conversation is on screen (or none).
  void setOpenConversation(String? linkId) {
    if (_openLinkId == linkId) return;
    _openLinkId = linkId;
    // Called while a screen is being built; tell listeners afterwards.
    scheduleMicrotask(() {
      if (hasListeners) notifyListeners();
    });
  }

  void _onConversation(String linkId, List<ChatMessage> messages) {
    final received = [
      for (final m in messages)
        if (m.receiverUserId == _userId) m,
    ];
    _incoming[linkId] = received;
    final seen = _seen[linkId];
    _seen[linkId] = {for (final m in received) m.messageId};
    notifyListeners();
    if (seen == null) return;
    for (final message in received) {
      if (!seen.contains(message.messageId) && !message.isRead) {
        _announce(message);
      }
    }
  }

  /// A genuinely new message (never history): a notification and, when
  /// automatic reading is on, the voice.
  void _announce(ChatMessage message) {
    _newMessages.add(message);
    final l10n = _strings();
    final spoken = l10n.newMessageSpoken(
      message.senderName,
      message.preview(l10n),
    );
    // A normal notification, also while the app is open, except for the
    // conversation already on screen.
    if (!_isAppInForeground() || message.linkId != _openLinkId) {
      final index = _accepted.indexWhere((l) => l.linkId == message.linkId);
      unawaited(
        _notifications.showMessage(
          id: NotificationService.messageAlertBaseId + (index < 0 ? 0 : index),
          title: l10n.newMessageTitle(message.senderName),
          body: message.preview(l10n),
          payload: payloadFor(message.linkId),
        ),
      );
    }
    if (_voice.automaticReadingEnabled && message.linkId != _openLinkId) {
      _voice.speak(spoken, priority: SpeechPriority.message);
    }
  }

  /// What READ_MESSAGE reads: the oldest unread message, otherwise the most
  /// recent one. `null` when there are no messages.
  String? messageToRead({String? messageId}) {
    final mine = [for (final l in _accepted) ...?_incoming[l.linkId]]
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    final message = messageId != null
        ? mine.where((m) => m.messageId == messageId).firstOrNull
        : mine.where((m) => !m.isRead).firstOrNull ?? mine.lastOrNull;
    if (message == null) return null;
    final l10n = _strings();
    return l10n.newMessageSpoken(message.senderName, message.preview(l10n));
  }

  @override
  void dispose() {
    _tapSubscription.cancel();
    _linkSubscription?.cancel();
    _friendSubscription?.cancel();
    _stopConversations();
    _newMessages.close();
    super.dispose();
  }
}
