import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_screen.dart';
import 'search_screen.dart';
import 'user_list_screen.dart';

class ConversationListScreen extends StatefulWidget {
  const ConversationListScreen({super.key});

  @override
  State<ConversationListScreen> createState() => _ConversationListScreenState();
}

class _ConversationListScreenState extends State<ConversationListScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  String _formatListTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[dt.weekday - 1];
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  String _getPreview(Map<String, dynamic> convData) {
    final type = (convData['lastMessageType'] ?? 'text').toString();
    final senderId = (convData['lastMessageSender'] ?? '').toString();
    final isMine = senderId == currentUserId;
    final prefix = isMine ? 'You: ' : '';

    switch (type) {
      case 'image':
        return '${prefix}Photo';
      case 'audio':
        return '${prefix}Voice message';
      case 'video':
        return '${prefix}Video';
      case 'beat':
        return '${prefix}Beat';
      default:
        final text = (convData['lastMessage'] ?? '').toString();
        return '$prefix$text';
    }
  }

  String _getInitials(String value) {
    if (value.isEmpty) return '?';
    return value[0].toUpperCase();
  }

  Color _getAvatarColor(String value) {
    const colors = [
      Color(0xFF1D9E75),
      Color(0xFF534AB7),
      Color(0xFFD85A30),
      Color(0xFF185FA5),
      Color(0xFF993556),
      Color(0xFF854F0B),
    ];
    if (value.isEmpty) return colors.first;
    final idx = value.codeUnitAt(0) % colors.length;
    return colors[idx];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: const Text(
          'Beatrhyzz Chat',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
        ],
      ),
      body: _buildConversationList(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => UserListScreen()),
          );
        },
        child: const Icon(Icons.chat, color: Colors.white),
      ),
    );
  }

  Widget _buildConversationList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .where('participants', arrayContains: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load conversations',
              style: TextStyle(color: Colors.red[400]),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        final docs = [...snapshot.data!.docs]
          ..sort((a, b) {
            final ta = a.data()['lastMessageTime'] as Timestamp?;
            final tb = b.data()['lastMessageTime'] as Timestamp?;
            if (ta == null && tb == null) return 0;
            if (ta == null) return 1;
            if (tb == null) return -1;
            return tb.compareTo(ta);
          });

        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, indent: 76, endIndent: 0),
          itemBuilder: (_, i) {
            final convId = docs[i].id;
            final convData = docs[i].data();

            final participants = List<String>.from(
              convData['participants'] ?? const <String>[],
            );
            final otherUid = participants.firstWhere(
              (id) => id != currentUserId,
              orElse: () => '',
            );

            if (otherUid.isEmpty) return const SizedBox.shrink();
            return _buildConvTile(convId, convData, otherUid);
          },
        );
      },
    );
  }

  Widget _buildConvTile(
    String convId,
    Map<String, dynamic> convData,
    String otherUid,
  ) {
    final unreadCount = (convData['unreadCount_$currentUserId'] ?? 0) as int;
    final lastTime = convData['lastMessageTime'] as Timestamp?;
    final preview = _getPreview(convData);
    final hasUnread = unreadCount > 0;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(otherUid)
          .snapshots(),
      builder: (_, userSnap) {
        final userData = userSnap.hasData && userSnap.data!.exists
            ? (userSnap.data!.data() ?? <String, dynamic>{})
            : <String, dynamic>{};

        final displayName = (userData['displayName'] ?? 'Unknown').toString();
        final beatrhyzId = (userData['beatrhyzId'] ?? '').toString();
        final isOnline = userData['isOnline'] == true;
        final initials = _getInitials(displayName);
        final avatarColor = _getAvatarColor(displayName);

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  conversationId: convId,
                  peerUid: otherUid,
                  peerDisplayName: displayName,
                  peerBeatrhyzId: beatrhyzId,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: avatarColor,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (isOnline)
                      Positioned(
                        bottom: 1,
                        right: 1,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: hasUnread
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            lastTime != null
                                ? _formatListTime(lastTime.toDate())
                                : '',
                            style: TextStyle(
                              fontSize: 11,
                              color: hasUnread
                                  ? Colors.green[700]
                                  : Colors.grey,
                              fontWeight: hasUnread
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              beatrhyzId.isNotEmpty
                                  ? '$beatrhyzId  •  $preview'
                                  : preview,
                              style: TextStyle(
                                fontSize: 13,
                                color: hasUnread
                                    ? Colors.black87
                                    : Colors.grey[600],
                                fontWeight: hasUnread
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (hasUnread) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                unreadCount > 99
                                    ? '99+'
                                    : unreadCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 72, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No conversations yet',
            style: TextStyle(fontSize: 16, color: Colors.grey[500]),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the chat button to start',
            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }
}
