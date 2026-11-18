import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Local Database Service/local_database.dart';

/// What a piece of feedback is about.
enum FeedbackTopic { aiAssistant, reminders, safety, messages, health, other }

/// Where the feedback form was opened from.
enum FeedbackSource { settings, aiChat }

/// One piece of feedback for the team, to improve the app.
class AppFeedback {
  const AppFeedback({
    required this.feedbackId,
    required this.userId,
    required this.role,
    required this.topic,
    required this.message,
    required this.languageCode,
    required this.source,
    required this.createdAt,
    this.rating,
    this.recentChat = const [],
  });

  final String feedbackId;
  final String userId;

  /// `elderly` or `caregiver`.
  final String role;
  final FeedbackTopic topic;

  /// 1 (very unhappy) to 5 (very happy), if given.
  final int? rating;
  final String message;
  final String languageCode;
  final FeedbackSource source;

  /// The last AI chat lines, only when the user chose to include them.
  final List<String> recentChat;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
    'feedbackId': feedbackId,
    'userId': userId,
    'role': role,
    'topic': topic.name,
    'rating': ?rating,
    'message': message,
    'languageCode': languageCode,
    'source': source.name,
    'recentChat': recentChat,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Sends feedback to `feedback/{id}` in Firestore, where only the team
/// reads it (the Firebase console); nobody can read it from the app. In
/// on-device mode it is kept on the phone.
class FeedbackRepository {
  FeedbackRepository(
    this.localDatabaseService,
    this.cloudDatabaseService, {
    this._uuid = const Uuid(),
  });

  final LocalDatabaseService localDatabaseService;
  final CloudDatabaseService? cloudDatabaseService;
  final Uuid _uuid;

  static const String collection = 'feedback';

  /// Longest message accepted (also enforced by the security rules).
  static const int maxLength = 2000;

  String newId() => _uuid.v4();

  Future<void> submit(AppFeedback feedback) async {
    final cloud = cloudDatabaseService;
    if (cloud == null) {
      await localDatabaseService.setCollection(collection, [
        ...localDatabaseService.getCollection(collection),
        feedback.toMap(),
      ]);
      return;
    }
    // Firestore sends it when the phone is online again; the user does not
    // wait for the server.
    unawaited(
      cloud
          .setDocument('$collection/${feedback.feedbackId}', feedback.toMap())
          .catchError((Object e) => debugPrint('Feedback not sent yet: $e')),
    );
  }

  /// Feedback kept on this phone (on-device mode).
  List<Map<String, dynamic>> stored() =>
      localDatabaseService.getCollection(collection);
}
