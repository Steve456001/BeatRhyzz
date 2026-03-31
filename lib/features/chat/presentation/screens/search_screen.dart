import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_screen.dart';

class SearchScreen extends StatefulWidget {
  final String? conversationId;
  final String? otherUserName;

  const SearchScreen({super.key, this.conversationId, this.otherUserName});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final TextEditingController _searchController = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client;

  late final TabController _tabController;
  String _query = '';

  List<Map<String, dynamic>> _userResults = [];
  List<Map<String, dynamic>> _messageResults = [];
  List<Map<String, dynamic>> _globalResults = [];

  bool _isSearchingUsers = false;
  bool _isSearchingMessages = false;
  bool _isSearchingGlobal = false;

  late final List<String> _tabs;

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

  @override
  void initState() {
    super.initState();
    _tabs = widget.conversationId != null
        ? ['In this chat', 'All chats']
        : ['People', 'All chats'];

    _tabController = TabController(length: _tabs.length, vsync: this);
    _searchController.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() => _query = q);

    if (q.length < 2) {
      setState(() {
        _userResults = [];
        _messageResults = [];
        _globalResults = [];
      });
      return;
    }

    if (widget.conversationId == null) {
      _searchUsers(q);
    } else {
      _searchInChat(q);
    }
    _searchGlobal(q);
  }

  Future<void> _searchUsers(String q) async {
    setState(() => _isSearchingUsers = true);
    try {
      final normalizedQuery = _normalizeQuery(q);
      final fireSnap = await FirebaseFirestore.instance
          .collection('users')
          .get();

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
        // Supabase unavailable/RLS blocked: continue with Firestore-only data.
      }

      final List<Map<String, dynamic>> results = [];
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

        final nameL = displayName.toLowerCase();
        final idL = beatrhyzId.toLowerCase();
        final isNameMatch = nameL.contains(q);
        final isIdMatch =
            normalizedQuery.isNotEmpty &&
            (idL.contains('#$normalizedQuery') ||
                idL.replaceFirst('#', '').contains(normalizedQuery));
        if (!isNameMatch && !isIdMatch) continue;

        results.add({
          'uid': uid,
          'displayName': displayName,
          'beatrhyzId': beatrhyzId,
          'isOnline': data['isOnline'] == true,
          'isCurrentUser': isCurrentUser,
        });
      }

      setState(() => _userResults = results);
    } catch (e) {
      debugPrint('User search error: $e');
    } finally {
      setState(() => _isSearchingUsers = false);
    }
  }

  Future<void> _searchInChat(String q) async {
    if (widget.conversationId == null) return;
    setState(() => _isSearchingMessages = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .get();

      final results = snap.docs
          .where((doc) {
            final data = doc.data();
            if (data['deletedForEveryone'] == true) return false;
            final deletedFor = List<String>.from(data['deletedFor'] ?? []);
            if (deletedFor.contains(currentUserId)) return false;
            if (data['messageType'] != 'text') return false;
            final text = (data['text'] ?? '').toString().toLowerCase();
            return text.contains(q);
          })
          .map(
            (doc) => {
              'messageId': doc.id,
              'conversationId': widget.conversationId,
              'otherName': widget.otherUserName ?? '',
              ...doc.data(),
            },
          )
          .toList();

      setState(() => _messageResults = results);
    } catch (e) {
      debugPrint('In-chat search error: $e');
    } finally {
      setState(() => _isSearchingMessages = false);
    }
  }

  Future<void> _searchGlobal(String q) async {
    setState(() => _isSearchingGlobal = true);
    try {
      final convSnap = await FirebaseFirestore.instance
          .collection('conversations')
          .where('participants', arrayContains: currentUserId)
          .get();

      final List<Map<String, dynamic>> allResults = [];

      for (final convDoc in convSnap.docs) {
        final convData = convDoc.data();
        final participants = List<String>.from(convData['participants'] ?? []);
        final otherUid = participants.firstWhere(
          (id) => id != currentUserId,
          orElse: () => '',
        );
        if (otherUid.isEmpty) continue;

        String otherName = otherUid;
        String otherBeatrhyzId = '';
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(otherUid)
              .get();
          final userData = userDoc.data() ?? <String, dynamic>{};
          otherName = (userData['displayName'] ?? otherUid).toString();
          otherBeatrhyzId = (userData['beatrhyzId'] ?? '').toString();
        } catch (_) {}

        final msgSnap = await FirebaseFirestore.instance
            .collection('conversations')
            .doc(convDoc.id)
            .collection('messages')
            .orderBy('timestamp', descending: true)
            .limit(200)
            .get();

        for (final msgDoc in msgSnap.docs) {
          final data = msgDoc.data();
          if (data['deletedForEveryone'] == true) continue;
          final deletedFor = List<String>.from(data['deletedFor'] ?? []);
          if (deletedFor.contains(currentUserId)) continue;
          if (data['messageType'] != 'text') continue;
          final text = (data['text'] ?? '').toString().toLowerCase();
          if (!text.contains(q)) continue;

          allResults.add({
            'messageId': msgDoc.id,
            'conversationId': convDoc.id,
            'otherName': otherName,
            'otherBeatrhyzId': otherBeatrhyzId,
            'otherUid': otherUid,
            ...data,
          });
        }
      }

      allResults.sort((a, b) {
        final ta = a['timestamp'];
        final tb = b['timestamp'];
        if (ta == null || tb == null) return 0;
        return tb.compareTo(ta);
      });

      setState(() => _globalResults = allResults);
    } catch (e) {
      debugPrint('Global search error: $e');
    } finally {
      setState(() => _isSearchingGlobal = false);
    }
  }

  String _getConvId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return sorted.join('_');
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    final dt = timestamp.toDate() as DateTime;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (diff.inDays == 1) return 'Yesterday';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Color _getAvatarColor(String value) {
    const colors = [
      Color(0xFF1D9E75),
      Color(0xFF534AB7),
      Color(0xFFD85A30),
      Color(0xFF185FA5),
      Color(0xFF993556),
    ];
    if (value.isEmpty) return colors[0];
    return colors[value.codeUnitAt(0) % colors.length];
  }

  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) {
      return Text(
        text,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }
    final lower = text.toLowerCase();
    final idx = lower.indexOf(query.toLowerCase());
    if (idx == -1) {
      return Text(
        text,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        children: [
          if (idx > 0) TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + query.length),
            style: const TextStyle(
              backgroundColor: Color(0xFFFFEB3B),
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          if (idx + query.length < text.length)
            TextSpan(text: text.substring(idx + query.length)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.green,
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: GoogleFonts.lexend(color: Colors.black87),
          cursorColor: Colors.green,
          decoration: InputDecoration(
            hintText: widget.conversationId == null
                ? 'Search users by display name or #id or messages...'
                : 'Search messages...',
            hintStyle: GoogleFonts.lexend(color: Colors.grey[500]),
            border: InputBorder.none,
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      _searchController.clear();
                    },
                  )
                : null,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFE0F2E0),
          labelStyle: GoogleFonts.lexend(fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.lexend(),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
          onTap: (_) => _onQueryChanged(),
        ),
      ),
      body: _query.length < 2
          ? _buildEmptyPrompt()
          : TabBarView(
              controller: _tabController,
              children: widget.conversationId != null
                  ? [
                      _buildMessageResults(
                        _messageResults,
                        _isSearchingMessages,
                      ),
                      _buildGlobalResults(),
                    ]
                  : [_buildUserResults(), _buildGlobalResults()],
            ),
    );
  }

  Widget _buildEmptyPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'Type at least 2 characters',
            style: GoogleFonts.lexend(fontSize: 15, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildUserResults() {
    if (_isSearchingUsers) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_userResults.isEmpty) {
      return _buildNoResults('No users found');
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _userResults.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, indent: 72, color: Color(0xFFE8E8EC)),
      itemBuilder: (_, i) {
        final user = _userResults[i];
        final displayName = (user['displayName'] ?? 'Unknown').toString();
        final beatrhyzId = (user['beatrhyzId'] ?? '').toString();
        final uid = (user['uid'] ?? '').toString();
        final isOnline = user['isOnline'] == true;
        final isCurrentUser = user['isCurrentUser'] == true;

        return ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                backgroundColor: _getAvatarColor(displayName),
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (isOnline)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 11,
                    height: 11,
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
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            isCurrentUser
                ? 'This is you'
                : (beatrhyzId.isNotEmpty
                      ? '$beatrhyzId  •  ${isOnline ? 'Online' : 'Offline'}'
                      : (isOnline ? 'Online' : 'Offline')),
            style: GoogleFonts.lexend(
              fontSize: 12,
              color: isOnline ? Colors.green : Colors.grey[600],
            ),
          ),
          onTap: isCurrentUser
              ? null
              : () {
                  final convId = _getConvId(currentUserId, uid);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        conversationId: convId,
                        peerUid: uid,
                        peerDisplayName: displayName,
                        peerBeatrhyzId: beatrhyzId,
                      ),
                    ),
                  );
                },
        );
      },
    );
  }

  Widget _buildMessageResults(
    List<Map<String, dynamic>> results,
    bool isLoading,
  ) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (results.isEmpty) {
      return _buildNoResults('No messages found');
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, indent: 16, color: Color(0xFFE8E8EC)),
      itemBuilder: (_, i) {
        final msg = results[i];
        final isMine = msg['senderId'] == currentUserId;
        final text = (msg['text'] ?? '').toString();
        final time = _formatTime(msg['timestamp']);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isMine ? Colors.green[700] : Colors.grey[400],
            radius: 20,
            child: Icon(
              isMine ? Icons.person : Icons.person_outline,
              color: Colors.white,
              size: 20,
            ),
          ),
          title: Text(
            isMine ? 'You' : (msg['otherName'] ?? '').toString(),
            style: GoogleFonts.lexend(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          subtitle: _buildHighlightedText(text, _query),
          trailing: Text(
            time,
            style: GoogleFonts.lexend(fontSize: 11, color: Colors.grey[600]),
          ),
          onTap: () {
            Navigator.pop(context, msg['messageId']);
          },
        );
      },
    );
  }

  Widget _buildGlobalResults() {
    if (_isSearchingGlobal) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_globalResults.isEmpty) {
      return _buildNoResults('No messages found');
    }

    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final msg in _globalResults) {
      final convId = msg['conversationId'] as String;
      grouped.putIfAbsent(convId, () => []).add(msg);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: grouped.length,
      itemBuilder: (_, i) {
        final convId = grouped.keys.elementAt(i);
        final msgs = grouped[convId]!;
        final otherName = (msgs.first['otherName'] ?? 'Unknown').toString();
        final otherBeatrhyzId = (msgs.first['otherBeatrhyzId'] ?? '')
            .toString();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: _getAvatarColor(otherName),
                    child: Text(
                      otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    otherName,
                    style: GoogleFonts.lexend(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  if (otherBeatrhyzId.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      otherBeatrhyzId,
                      style: GoogleFonts.lexend(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F4F6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE0E0E6)),
                    ),
                    child: Text(
                      '${msgs.length} result${msgs.length > 1 ? 's' : ''}',
                      style: GoogleFonts.lexend(
                        fontSize: 11,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...msgs.map((msg) {
              final isMine = msg['senderId'] == currentUserId;
              final text = (msg['text'] ?? '').toString();
              final time = _formatTime(msg['timestamp']);

              return InkWell(
                onTap: () {
                  final otherUid = (msg['otherUid'] ?? '').toString();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        conversationId: convId,
                        peerUid: otherUid,
                        peerDisplayName: otherName,
                        peerBeatrhyzId: otherBeatrhyzId,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(48, 4, 16, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMine ? 'You' : otherName,
                              style: GoogleFonts.lexend(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            _buildHighlightedText(text, _query),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        time,
                        style: GoogleFonts.lexend(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const Divider(height: 1, color: Color(0xFFE8E8EC)),
          ],
        );
      },
    );
  }

  Widget _buildNoResults(String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(
            msg,
            style: GoogleFonts.lexend(fontSize: 15, color: Colors.grey[600]),
          ),
          const SizedBox(height: 6),
          Text(
            '"$_query"',
            style: GoogleFonts.lexend(
              fontSize: 13,
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
