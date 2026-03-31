import 'dart:io';

import 'package:beatrhyz/features/auth/presentation/providers/auth_provider.dart';
import 'package:beatrhyz/features/chat/presentation/providers/chat_provider.dart';
import 'package:beatrhyz/features/chat/presentation/screens/search_screen.dart';
import 'package:beatrhyz/features/vocie_call/active_call_screen.dart';
import 'package:beatrhyz/features/vocie_call/call_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.peerUid,
    this.peerDisplayName,
    this.peerBeatrhyzId,
  });

  final String conversationId;
  final String peerUid;
  final String? peerDisplayName;
  final String? peerBeatrhyzId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _uploadingMedia = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final txt = _controller.text.trim();
    if (txt.isEmpty) return;
    _controller.clear();
    await ref
        .read(chatNotifierProvider.notifier)
        .sendMessage(conversationId: widget.conversationId, text: txt);
  }

  Future<void> _sendMedia(File file, String type) async {
    setState(() => _uploadingMedia = true);
    try {
      await ref
          .read(chatNotifierProvider.notifier)
          .sendMediaMessage(
            conversationId: widget.conversationId,
            file: file,
            mediaType: type,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      if (mounted) setState(() => _uploadingMedia = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    await _sendMedia(File(picked.path), 'image');
  }

  Future<void> _pickVideo() async {
    final picked = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    await _sendMedia(File(picked.path), 'video');
  }

  Future<void> _pickAudio({required bool isBeat}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'aac', 'm4a', 'wav'],
    );
    final path = result?.files.single.path;
    if (path == null || path.isEmpty) return;
    await _sendMedia(File(path), isBeat ? 'beat' : 'audio');
  }

  Future<void> _openLink(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cannot open media URL')));
    }
  }

  Widget _buildMessageBody(ChatMessage m, bool mine) {
    if (m.deletedForEveryone) {
      return Text(
        'Message deleted',
        style: GoogleFonts.lexend(
          color: mine ? Colors.white70 : const Color(0xFF2C2C3E),
          fontSize: 13,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    switch (m.messageType) {
      case 'image':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                m.text,
                width: 180,
                height: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  'Image not available',
                  style: GoogleFonts.lexend(
                    color: mine ? Colors.white : const Color(0xFF2C2C3E),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _openLink(m.text),
              child: Text(
                'Open image',
                style: GoogleFonts.lexend(
                  color: mine ? Colors.white : const Color(0xFF1D4ED8),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        );
      case 'video':
      case 'audio':
      case 'beat':
        final label = m.messageType == 'video'
            ? 'Open video'
            : m.messageType == 'beat'
            ? 'Open beat'
            : 'Open audio';
        return InkWell(
          onTap: () => _openLink(m.text),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                m.messageType == 'video'
                    ? Icons.videocam_rounded
                    : Icons.audiotrack_rounded,
                color: mine ? Colors.white : const Color(0xFF2C2C3E),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.lexend(
                  color: mine ? Colors.white : const Color(0xFF1D4ED8),
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        );
      default:
        return Text(
          m.text,
          style: GoogleFonts.lexend(
            color: mine ? Colors.white : const Color(0xFF2C2C3E),
            fontSize: 13,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = ref.watch(authStateProvider).value?.uid ?? '';
    final messages = ref.watch(messagesProvider(widget.conversationId));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.green,
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(widget.peerUid)
              .snapshots(),
          builder: (context, snapshot) {
            final data = snapshot.data?.data() ?? <String, dynamic>{};
            final displayName =
                (data['displayName'] ?? widget.peerDisplayName ?? 'Unknown')
                    .toString();
            final beatrhyzId =
                (data['beatrhyzId'] ?? widget.peerBeatrhyzId ?? '').toString();
            final isOnline = data['isOnline'] == true;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayName,
                  style: GoogleFonts.lexend(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      beatrhyzId,
                      style: GoogleFonts.lexend(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isOnline ? 'Online' : 'Offline',
                      style: GoogleFonts.lexend(
                        color: isOnline
                            ? const Color(0xFFDBFFDB)
                            : Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            onPressed: () async {
              final callNotifier = ref.read(callProvider.notifier);
              final myUid = ref.watch(authStateProvider).value?.uid ?? '';
              await callNotifier.startCall(
                callerId: myUid,
                receiverId: widget.peerUid,
                callerName: 'Me',
                callerBeatrhyzId: '',
              );
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActiveCallScreen()),
                );
              }
            },
            icon: const Icon(Icons.call_rounded, color: Colors.white),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SearchScreen(
                    conversationId: widget.conversationId,
                    otherUserName: widget.peerDisplayName ?? widget.peerUid,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'Message start pannunga',
                      style: GoogleFonts.lexend(color: const Color(0xFF9898A8)),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final m = items[i];
                    final mine = m.senderId == myUid;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        constraints: const BoxConstraints(maxWidth: 280),
                        decoration: BoxDecoration(
                          color: mine ? Colors.green : const Color(0xFFEEEEF4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _buildMessageBody(m, mine),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Chat error: $e')),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        TextButton.icon(
                          onPressed: _uploadingMedia ? null : _pickImage,
                          icon: const Icon(Icons.image_rounded),
                          label: const Text('Image'),
                        ),
                        TextButton.icon(
                          onPressed: _uploadingMedia ? null : _pickVideo,
                          icon: const Icon(Icons.videocam_rounded),
                          label: const Text('Video'),
                        ),
                        TextButton.icon(
                          onPressed: _uploadingMedia
                              ? null
                              : () => _pickAudio(isBeat: false),
                          icon: const Icon(Icons.mic_rounded),
                          label: const Text('Audio'),
                        ),
                        TextButton.icon(
                          onPressed: _uploadingMedia
                              ? null
                              : () => _pickAudio(isBeat: true),
                          icon: const Icon(Icons.library_music_rounded),
                          label: const Text('Beat'),
                        ),
                        if (_uploadingMedia)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: 'Type message...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
