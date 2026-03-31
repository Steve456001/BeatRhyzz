import 'dart:io';

import 'package:beatrhyz/features/auth/presentation/providers/auth_provider.dart';
import 'package:beatrhyz/features/chat/data/datasources/cloudinary_datasource.dart';
import 'package:beatrhyz/features/chat/services/chat_push_notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime? timestamp;
  final String messageType;
  final bool edited;
  final bool deletedForEveryone;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.messageType,
    required this.edited,
    required this.deletedForEveryone,
  });

  factory ChatMessage.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return ChatMessage(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      text: (data['text'] ?? '').toString(),
      timestamp: (data['timestamp'] is Timestamp)
          ? (data['timestamp'] as Timestamp).toDate()
          : null,
      messageType: (data['messageType'] ?? 'text').toString(),
      edited: (data['edited'] as bool?) ?? false,
      deletedForEveryone: (data['deletedForEveryone'] as bool?) ?? false,
    );
  }
}

final messagesProvider = StreamProvider.family<List<ChatMessage>, String>((
  ref,
  conversationId,
) {
  if (conversationId.isEmpty) return const Stream.empty();

  final currentUid = ref.watch(authStateProvider).value?.uid ?? '';

  return FirebaseFirestore.instance
      .collection('conversations')
      .doc(conversationId)
      .collection('messages')
      .orderBy('timestamp', descending: false)
      .snapshots()
      .map((snapshot) {
        final visible = <ChatMessage>[];
        for (final doc in snapshot.docs) {
          final deletedFor =
              (doc.data()['deletedFor'] as List<dynamic>? ?? const <dynamic>[])
                  .map((e) => e.toString())
                  .toList();
          if (currentUid.isNotEmpty && deletedFor.contains(currentUid)) {
            continue;
          }
          visible.add(ChatMessage.fromDoc(doc));
        }
        return visible;
      });
});

final onlineStatusProvider = StreamProvider.family<bool, String>((ref, uid) {
  if (uid.isEmpty) return const Stream.empty();

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => (doc.data()?['isOnline'] as bool?) ?? false);
});

class ChatNotifier extends StateNotifier<AsyncValue<void>> {
  ChatNotifier(this.ref) : super(const AsyncValue.data(null));

  final Ref ref;
  final CloudinaryDatasource _cloudinary = CloudinaryDatasource();
  final ChatPushNotificationService _pushService =
      ChatPushNotificationService();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String get _uid => ref.read(authStateProvider).value?.uid ?? '';

  Future<void> sendMessage({
    required String conversationId,
    required String text,
    String messageType = 'text',
    String? forwardedFrom,
  }) async {
    if (_uid.isEmpty || conversationId.isEmpty || text.trim().isEmpty) {
      debugPrint('⚠️ [Chat] sendMessage skipped due to invalid input');
      return;
    }

    debugPrint(
      '💬 [Chat] Sending $messageType message in $conversationId by $_uid',
    );

    state = const AsyncValue.loading();
    try {
      final convRef = _firestore
          .collection('conversations')
          .doc(conversationId);
      final msgRef = convRef.collection('messages').doc();
      final now = FieldValue.serverTimestamp();
      final participantsFromId = conversationId.split('_');

      await msgRef.set({
        'senderId': _uid,
        'text': text.trim(),
        'messageType': messageType,
        'timestamp': now,
        'status': 'sent',
        'reactions': <String, dynamic>{},
        'deletedFor': <String>[],
        'deletedForEveryone': false,
        'edited': false,
        'editedAt': null,
        'forwardedFrom': forwardedFrom,
      });

      await convRef.set({
        if (participantsFromId.length == 2) 'participants': participantsFromId,
        'lastMessage': _previewText(messageType, text.trim()),
        'lastMessageTime': now,
        'lastMessageType': messageType,
        'lastMessageSender': _uid,
      }, SetOptions(merge: true));

      if (participantsFromId.length == 2) {
        final recipientUid = participantsFromId.firstWhere(
          (id) => id != _uid,
          orElse: () => '',
        );
        if (recipientUid.isNotEmpty) {
          try {
            await _pushService.sendChatPush(
              senderUid: _uid,
              recipientUid: recipientUid,
              conversationId: conversationId,
              messageType: messageType,
              text: text.trim(),
            );
          } catch (pushError) {
            debugPrint('⚠️ [Push] sendChatPush failed: $pushError');
          }
        }
      }

      debugPrint('✅ [Chat] Message sent successfully');
      state = const AsyncValue.data(null);
    } catch (e, st) {
      debugPrint('💥 [Chat] sendMessage failed: $e');
      state = AsyncValue.error(e, st);
    }
  }

  String _previewText(String messageType, String text) {
    switch (messageType) {
      case 'image':
        return 'Photo';
      case 'audio':
        return 'Voice message';
      case 'video':
        return 'Video';
      case 'beat':
        return 'Beat';
      default:
        return text;
    }
  }

  Future<void> sendMediaMessage({
    required String conversationId,
    required File file,
    required String mediaType,
  }) async {
    debugPrint('📎 [Chat] Uploading media type=$mediaType path=${file.path}');
    String? mediaUrl;
    switch (mediaType) {
      case 'image':
        mediaUrl = await _cloudinary.uploadImage(file);
        break;
      case 'audio':
        mediaUrl = await _cloudinary.uploadAudio(file);
        break;
      case 'video':
        mediaUrl = await _cloudinary.uploadVideo(file);
        break;
      case 'beat':
        mediaUrl = await _cloudinary.uploadBeat(file);
        break;
      default:
        mediaUrl = null;
    }

    if (mediaUrl == null || mediaUrl.isEmpty) {
      debugPrint('❌ [Chat] Media upload failed for type=$mediaType');
      throw Exception('Failed to upload $mediaType');
    }

    debugPrint('🔗 [Chat] Media uploaded url=$mediaUrl');

    await sendMessage(
      conversationId: conversationId,
      text: mediaUrl,
      messageType: mediaType,
    );
  }

  Future<void> editMessage({
    required String conversationId,
    required String messageId,
    required String newText,
  }) async {
    if (newText.trim().isEmpty) return;
    await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .doc(messageId)
        .update({
          'text': newText.trim(),
          'edited': true,
          'editedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteMessage({
    required String conversationId,
    required String messageId,
    bool forEveryone = false,
  }) async {
    final messageRef = _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .doc(messageId);

    if (forEveryone) {
      await messageRef.update({'deletedForEveryone': true, 'text': ''});
      return;
    }

    if (_uid.isEmpty) return;
    await messageRef.update({
      'deletedFor': FieldValue.arrayUnion([_uid]),
    });
  }

  Future<void> reactToMessage({
    required String conversationId,
    required String messageId,
    required String emoji,
  }) async {
    if (_uid.isEmpty) return;
    await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .doc(messageId)
        .set({
          'reactions': {_uid: emoji},
        }, SetOptions(merge: true));
  }

  Future<void> forwardMessage({
    required String targetConversationId,
    required ChatMessage message,
  }) async {
    await sendMessage(
      conversationId: targetConversationId,
      text: message.text,
      messageType: message.messageType,
      forwardedFrom: message.senderId,
    );
  }
}

final chatNotifierProvider =
    StateNotifierProvider<ChatNotifier, AsyncValue<void>>((ref) {
      return ChatNotifier(ref);
    });
