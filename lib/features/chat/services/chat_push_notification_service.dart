import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:googleapis_auth/auth_io.dart';

class ChatPushNotificationService {
  static const _firebaseMessagingScope =
      'https://www.googleapis.com/auth/firebase.messaging';

  final FirebaseFirestore _firestore;

  ChatPushNotificationService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Map<String, dynamic>> _loadServiceAccountJson() async {
    try {
      final content = await rootBundle.loadString(
        'assets/service-account.json',
      );
      return Map<String, dynamic>.from(jsonDecode(content));
    } catch (_) {
      final fallback = await rootBundle.loadString(
        'asset/service-account.json',
      );
      return Map<String, dynamic>.from(jsonDecode(fallback));
    }
  }

  String _previewForType(String type, String text) {
    switch (type) {
      case 'image':
        return 'sent a photo';
      case 'audio':
        return 'sent a voice message';
      case 'video':
        return 'sent a video';
      case 'beat':
        return 'sent a beat';
      default:
        return text.trim().isEmpty ? 'sent a message' : text.trim();
    }
  }

  Future<void> sendChatPush({
    required String senderUid,
    required String recipientUid,
    required String conversationId,
    required String messageType,
    required String text,
  }) async {
    if (recipientUid.isEmpty || recipientUid == senderUid) {
      debugPrint('ℹ️ [Push] Recipient missing or self. Push skipped');
      return;
    }

    final recipientDoc = await _firestore
        .collection('users')
        .doc(recipientUid)
        .get();
    final recipientData = recipientDoc.data() ?? <String, dynamic>{};
    final token = (recipientData['fcmToken'] ?? '').toString().trim();
    if (token.isEmpty) {
      debugPrint('⚠️ [Push] Recipient token empty for uid=$recipientUid');
      return;
    }

    final senderDoc = await _firestore.collection('users').doc(senderUid).get();
    final senderData = senderDoc.data() ?? <String, dynamic>{};
    final senderName = (senderData['displayName'] ?? 'BeatRhyz User')
        .toString()
        .trim();

    final serviceAccountJson = await _loadServiceAccountJson();
    final projectId = (serviceAccountJson['project_id'] ?? '').toString();
    if (projectId.isEmpty) {
      debugPrint('❌ [Push] project_id missing in service-account.json');
      return;
    }

    final creds = ServiceAccountCredentials.fromJson(serviceAccountJson);
    final client = await clientViaServiceAccount(creds, const [
      _firebaseMessagingScope,
    ]);

    try {
      final uri = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
      );
      final body = {
        'message': {
          'token': token,
          'notification': {
            'title': senderName,
            'body': _previewForType(messageType, text),
          },
          'data': {
            'type': 'chat_message',
            'conversationId': conversationId,
            'senderUid': senderUid,
            'messageType': messageType,
          },
          'android': {
            'priority': 'HIGH',
            'notification': {'channel_id': 'chat_messages'},
          },
        },
      };

      final response = await client.post(
        uri,
        headers: {'content-type': 'application/json; charset=utf-8'},
        body: jsonEncode(body),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '❌ [Push] FCM send failed (${response.statusCode}): ${response.body}',
        );
        return;
      }

      debugPrint('✅ [Push] Notification sent to uid=$recipientUid');
    } finally {
      client.close();
    }
  }
}
