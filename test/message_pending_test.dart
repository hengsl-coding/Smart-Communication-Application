import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Message Repository/message.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';

/// Lets a test decide which records are still waiting to upload, as
/// Firestore reports while the phone is offline.
class _StatusCloud extends CloudDatabaseService {
  _StatusCloud()
    : super(
        FirebaseExternal(
          auth: MockFirebaseAuth(),
          firestore: FakeFirebaseFirestore(),
        ),
      );

  final records =
      StreamController<List<({Map<String, dynamic> data, bool pending})>>();

  @override
  Stream<List<({Map<String, dynamic> data, bool pending})>>
  watchCollectionWithStatus(String path) => records.stream;
}

Map<String, dynamic> _message(String id, String sentAt) => {
  'messageId': id,
  'linkId': 'elder_carer',
  'senderUserId': 'elder',
  'senderName': 'Ah Kow',
  'receiverUserId': 'carer',
  'messageText': 'Hi',
  'sentAt': sentAt,
  'isRead': false,
};

void main() {
  test('a message sent offline shows as waiting until it uploads', () async {
    final cloud = _StatusCloud();
    final updates = MessageRepository(cloud)
        .watchConversation('elder_carer')
        .take(2)
        .toList();

    // No internet: the newest message is only on this phone.
    cloud.records.add([
      (data: _message('m2', '2030-01-01T09:01:00'), pending: true),
      (data: _message('m1', '2030-01-01T09:00:00'), pending: false),
    ]);
    // Back online: it reached the server.
    cloud.records.add([
      (data: _message('m1', '2030-01-01T09:00:00'), pending: false),
      (data: _message('m2', '2030-01-01T09:01:00'), pending: false),
    ]);

    final [offline, online] = await updates;
    expect(offline.map((m) => m.messageId), [
      'm1',
      'm2',
    ], reason: 'oldest first');
    expect(offline.map((m) => m.isPending), [false, true]);
    expect(online.map((m) => m.isPending), [false, false]);
    // The waiting state is never saved with the message.
    expect(offline.last.toMap().containsKey('isPending'), isFalse);
  });
}
