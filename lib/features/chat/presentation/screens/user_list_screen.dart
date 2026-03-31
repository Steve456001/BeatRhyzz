import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_screen.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController _searchController = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client;

  String _query = '';

  String _normalizeId(String input) {
    var value = input.trim().toLowerCase();
    if (value.isEmpty) {
      return '';
    }
    if (value.startsWith('@') || value.startsWith('#')) {
      value = value.substring(1);
    }
    return '#$value';
  }

  String _normalizeQuery(String input) {
    var value = input.trim().toLowerCase();
    if (value.startsWith('@') || value.startsWith('#')) {
      value = value.substring(1);
    }
    return value;
  }

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    final fireSnap = await FirebaseFirestore.instance.collection('users').get();
    final normalizedQuery = _normalizeQuery(_query);

    final Map<String, Map<String, String>> supaByEmail = {};
    try {
      final rows = await _supabase
          .from('user_info')
          .select('display_name,beatrhyz_id,email');
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final email = (row['email'] ?? '').toString().trim().toLowerCase();
        if (email.isEmpty) continue;
        supaByEmail[email] = {
          'displayName': (row['display_name'] ?? '').toString().trim(),
          'beatrhyzId': (row['beatrhyz_id'] ?? '').toString().trim(),
        };
      }
    } catch (_) {
      // Supabase unavailable/RLS blocked: continue with Firestore-only list.
    }

    final List<Map<String, dynamic>> users = [];
    final q = _query.toLowerCase();

    for (final doc in fireSnap.docs) {
      final data = doc.data();
      final uid = (data['uid'] ?? doc.id).toString();
      final isCurrentUser = uid == currentUserId;

      final email = (data['email'] ?? '').toString().trim().toLowerCase();
      final supa = supaByEmail[email];

      final displayName =
          ((data['displayName'] ?? '').toString().trim().isNotEmpty)
          ? (data['displayName'] ?? '').toString().trim()
          : ((supa?['displayName'] ?? '').isNotEmpty
                ? supa!['displayName']!
                : 'Unknown');

      final rawBeatrhyzId =
          ((data['beatrhyzId'] ?? '').toString().trim().isNotEmpty)
          ? (data['beatrhyzId'] ?? '').toString().trim()
          : (supa?['beatrhyzId'] ?? '');
      final beatrhyzId = _normalizeId(rawBeatrhyzId);

      if (q.length >= 2) {
        final displayLower = displayName.toLowerCase();
        final idLower = beatrhyzId.toLowerCase();
        final matches =
            displayLower.contains(q) ||
            (normalizedQuery.isNotEmpty &&
                (idLower.contains('#$normalizedQuery') ||
                    idLower.replaceFirst('#', '').contains(normalizedQuery)));
        if (!matches) continue;
      }

      users.add({
        'uid': uid,
        'displayName': displayName,
        'beatrhyzId': beatrhyzId,
        'isOnline': data['isOnline'] == true,
        'isCurrentUser': isCurrentUser,
      });
    }

    users.sort(
      (a, b) => (a['displayName'] as String).toLowerCase().compareTo(
        (b['displayName'] as String).toLowerCase(),
      ),
    );

    return users;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String getConversationId(String otherUserId) {
    final ids = [currentUserId, otherUserId]..sort();
    return ids.join('_');
  }

  Color _getAvatarColor(String value) {
    const colors = [
      Color(0xFF1D9E75),
      Color(0xFF534AB7),
      Color(0xFFD85A30),
      Color(0xFF185FA5),
      Color(0xFF993556),
    ];
    if (value.isEmpty) return colors.first;
    return colors[value.codeUnitAt(0) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: Text('Users', style: GoogleFonts.lexend(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: TextField(
              controller: _searchController,
              style: GoogleFonts.lexend(color: Colors.black87),
              cursorColor: Colors.green,
              decoration: InputDecoration(
                hintText: 'Search by display name or #id',
                hintStyle: GoogleFonts.lexend(color: Colors.grey[500]),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF4F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(_query),
        future: _loadUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Failed to load users',
                style: GoogleFonts.lexend(color: Colors.red[400]),
              ),
            );
          }

          final otherUsers = snapshot.data ?? [];

          if (_query.length >= 2 && otherUsers.isEmpty) {
            return Center(
              child: Text(
                'No users found',
                style: GoogleFonts.lexend(color: Colors.grey[600]),
              ),
            );
          }

          if (otherUsers.isEmpty) {
            return Center(
              child: Text(
                'Type minimum 2 characters to search',
                style: GoogleFonts.lexend(color: Colors.grey[600]),
              ),
            );
          }

          return ListView.separated(
            itemCount: otherUsers.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: Color(0xFFE8E8EC), indent: 72),
            itemBuilder: (context, index) {
              final user = otherUsers[index];
              final displayName = (user['displayName'] ?? 'Unknown').toString();
              final beatrhyzId = (user['beatrhyzId'] ?? '').toString();
              final otherUid = (user['uid'] ?? '').toString();
              final isOnline = user['isOnline'] == true;
              final isCurrentUser = user['isCurrentUser'] == true;

              return ListTile(
                leading: Stack(
                  children: [
                    CircleAvatar(
                      backgroundColor: _getAvatarColor(displayName),
                      child: Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    if (isOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                title: Text(
                  displayName,
                  style: GoogleFonts.lexend(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  isCurrentUser ? 'This is you' : beatrhyzId,
                  style: GoogleFonts.lexend(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(Icons.chat, color: Colors.green),
                onTap: isCurrentUser
                    ? null
                    : () {
                        final convId = getConversationId(otherUid);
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
              );
            },
          );
        },
      ),
    );
  }
}
