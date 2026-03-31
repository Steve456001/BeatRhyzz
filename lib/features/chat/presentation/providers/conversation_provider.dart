import 'package:beatrhyz/features/auth/presentation/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConversationItem {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String lastMessageType;
  final String lastMessageSender;
  final int unreadCount;

  const ConversationItem({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageType,
    required this.lastMessageSender,
    required this.unreadCount,
  });

  factory ConversationItem.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String currentUid,
  ) {
    final data = doc.data();
    return ConversationItem(
      id: doc.id,
      participants: (data['participants'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      lastMessageTime: (data['lastMessageTime'] is Timestamp)
          ? (data['lastMessageTime'] as Timestamp).toDate()
          : null,
      lastMessageType: (data['lastMessageType'] ?? 'text').toString(),
      lastMessageSender: (data['lastMessageSender'] ?? '').toString(),
      unreadCount: (data['unreadCount_$currentUid'] as int?) ?? 0,
    );
  }
}

final firestoreChatProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final conversationsProvider =
    StreamProvider.family<List<ConversationItem>, String>((ref, uid) {
      if (uid.isEmpty) return const Stream.empty();

      return ref
          .watch(firestoreChatProvider)
          .collection('conversations')
          .where('participants', arrayContains: uid)
          .orderBy('lastMessageTime', descending: true)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => ConversationItem.fromDoc(doc, uid))
                .toList();
          });
    });

final totalUnreadCountProvider = Provider<int>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid ?? '';
  if (uid.isEmpty) return 0;

  final conversations = ref.watch(conversationsProvider(uid));
  return conversations.maybeWhen(
    data: (items) => items.fold<int>(0, (sum, item) => sum + item.unreadCount),
    orElse: () => 0,
  );
});

class ConversationNotifier
    extends StateNotifier<AsyncValue<List<ConversationItem>>> {
  ConversationNotifier(this.ref) : super(const AsyncValue.loading());

  final Ref ref;

  void bind(String uid) {
    if (uid.isEmpty) {
      state = const AsyncValue.data([]);
      return;
    }

    ref.listen<AsyncValue<List<ConversationItem>>>(
      conversationsProvider(uid),
      (_, next) => state = next,
      fireImmediately: true,
    );
  }
}

final conversationNotifierProvider =
    StateNotifierProvider<
      ConversationNotifier,
      AsyncValue<List<ConversationItem>>
    >((ref) {
      final notifier = ConversationNotifier(ref);
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      notifier.bind(uid);
      return notifier;
    });
