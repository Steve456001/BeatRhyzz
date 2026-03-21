import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyMusicPage extends StatefulWidget {
  const MyMusicPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.onSongTap,
    required this.player,
    required this.currentAsset,
  });
  final Color surface, dark, muted, accent;
  final AudioPlayer player;
  final String currentAsset;
  final void Function(Map<String, String> song) onSongTap;

  @override
  State<MyMusicPage> createState() => _MyMusicPageState();
}

class _MyMusicPageState extends State<MyMusicPage> {
  List<Map<String, String>> _songs = [];
  bool _loading = true;
  bool _permDenied = false;

  final Set<String> _expandedFolders = {};
  final Map<String, GlobalKey> _folderKeys = {};
  final ScrollController _scrollCtrl = ScrollController();

  static const String _cacheKey = 'my_music_cache';

  @override
  void initState() {
    super.initState();
    // ── No default expanded folder — all collapsed on open ──
    _loadFromCacheThenScan();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToFolder(String folderName) {
    final key = _folderKeys[folderName];
    if (key?.currentContext == null) return;
    Future.delayed(const Duration(milliseconds: 250), () {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.0,
      );
    });
  }

  Future<void> _loadFromCacheThenScan() async {
    await _loadCache();
    _requestPermAndScan();
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached != null) {
        final list = (jsonDecode(cached) as List)
            .cast<Map<String, dynamic>>()
            .map((e) => e.cast<String, String>())
            .toList();
        if (mounted && list.isNotEmpty) {
          setState(() {
            _songs = list;
            _loading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('⚠️ [MyMusic] Cache load error: $e');
    }
  }

  Future<void> _saveCache(List<Map<String, String>> songs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(songs));
    } catch (e) {
      debugPrint('⚠️ [MyMusic] Cache save error: $e');
    }
  }

  Future<void> _requestPermAndScan() async {
    try {
      PermissionStatus status = await Permission.audio.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        status = await Permission.storage.request();
      }
      if (status.isGranted || status.isLimited) {
        await _scanMusicFiles();
      } else {
        if (mounted && _songs.isEmpty) {
          setState(() {
            _loading = false;
            _permDenied = true;
          });
        } else {
          if (mounted) setState(() => _loading = false);
        }
      }
    } catch (e) {
      debugPrint('⚠️ [MyMusic] Permission error: $e');
      await _scanMusicFiles();
    }
  }

  Future<void> _scanMusicFiles() async {
    final List<Map<String, String>> found = [];
    final dirs = [
      '/storage/emulated/0/Music',
      '/storage/emulated/0/Download',
      '/storage/emulated/0/Downloads',
      '/sdcard/Music',
      '/sdcard/Download',
    ];
    for (final dirPath in dirs) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;
      try {
        await for (final entity in dir.list(recursive: true)) {
          if (entity is File) {
            final path = entity.path.toLowerCase();
            if (path.endsWith('.mp3') ||
                path.endsWith('.m4a') ||
                path.endsWith('.aac') ||
                path.endsWith('.flac') ||
                path.endsWith('.ogg') ||
                path.endsWith('.wav')) {
              final name = entity.path.split('/').last;
              final title = name.contains('.')
                  ? name.substring(0, name.lastIndexOf('.'))
                  : name;
              if (title.startsWith('.')) continue;
              final folder = entity.path.split('/').reversed.skip(1).first;
              found.add({
                'title': title,
                'artist': 'Local Music',
                'audioAsset': entity.path,
                'albumArt': '',
                'path': entity.path,
                'folder': folder,
              });
            }
          }
        }
      } catch (e) {
        debugPrint('⚠️ [MyMusic] Scan error: $e');
      }
    }
    found.sort(
      (a, b) => a['title']!.toLowerCase().compareTo(b['title']!.toLowerCase()),
    );
    if (found.isNotEmpty) await _saveCache(found);
    if (mounted)
      setState(() {
        _songs = found;
        _loading = false;
      });
  }

  Map<String, List<Map<String, String>>> get _grouped {
    final Map<String, List<Map<String, String>>> groups = {
      'All Songs': List.from(_songs),
    };
    for (final song in _songs) {
      final folder = song['folder'] ?? 'Other';
      groups.putIfAbsent(folder, () => []).add(song);
    }
    return groups;
  }

  // ── Single tap handler for both container + icon ──
  void _handleSongTap(Map<String, String> song) {
    final isCurrent = song['audioAsset'] == widget.currentAsset;
    if (isCurrent) {
      // ── Same song → toggle play/pause ──
      widget.player.playing ? widget.player.pause() : widget.player.play();
    } else {
      // ── Different song → load + navigate to playing page ──
      widget.onSongTap(song);
    }
  }

  @override
  Widget build(BuildContext context) {
    final surface = widget.surface;
    final dark = widget.dark;
    final muted = widget.muted;
    final accent = widget.accent;

    if (_loading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: accent),
            const SizedBox(height: 14),
            Text(
              'Scanning music...',
              style: GoogleFonts.lexend(color: muted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (_permDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.music_off_rounded, color: muted, size: 56),
              const SizedBox(height: 16),
              Text(
                'Storage permission needed',
                style: GoogleFonts.lexend(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Allow BeatRhyz to access your music files',
                textAlign: TextAlign.center,
                style: GoogleFonts.lexend(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () async {
                  await openAppSettings();
                  setState(() {
                    _loading = true;
                    _permDenied = false;
                  });
                  await _requestPermAndScan();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C2E),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.20),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Open Settings',
                    style: GoogleFonts.lexend(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.library_music_outlined, color: muted, size: 56),
              const SizedBox(height: 14),
              Text(
                'No music found',
                style: GoogleFonts.lexend(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Add mp3 files to Music or Download folder',
                textAlign: TextAlign.center,
                style: GoogleFonts.lexend(color: muted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  setState(() => _loading = true);
                  _scanMusicFiles();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.90),
                        blurRadius: 8,
                        offset: const Offset(-3, -3),
                      ),
                      BoxShadow(
                        color: const Color(0xFFA8A8B8).withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(3, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded, color: accent, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Refresh',
                        style: GoogleFonts.lexend(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<PlayerState>(
      stream: widget.player.playerStateStream,
      builder: (_, snap) {
        final isPlaying = snap.data?.playing ?? false;
        final grouped = _grouped;
        final folders = grouped.keys.toList();

        return Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  Text(
                    'My Music',
                    style: GoogleFonts.lexend(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_songs.length} songs',
                      style: GoogleFonts.lexend(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _loading = true);
                      _scanMusicFiles();
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.90),
                            blurRadius: 6,
                            offset: const Offset(-2, -2),
                          ),
                          BoxShadow(
                            color: const Color(0xFFA8A8B8).withOpacity(0.35),
                            blurRadius: 6,
                            offset: const Offset(2, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: accent,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 160),
                itemCount: folders.length,
                itemBuilder: (_, fi) {
                  final folderName = folders[fi];
                  final songs = grouped[folderName]!;
                  final isExpanded = _expandedFolders.contains(folderName);
                  _folderKeys.putIfAbsent(folderName, () => GlobalKey());

                  IconData folderIcon = Icons.folder_rounded;
                  if (folderName == 'All Songs')
                    folderIcon = Icons.library_music_rounded;
                  else if (folderName.toLowerCase().contains('download'))
                    folderIcon = Icons.download_rounded;
                  else if (folderName.toLowerCase().contains('telegram'))
                    folderIcon = Icons.send_rounded;
                  else if (folderName.toLowerCase().contains('whatsapp'))
                    folderIcon = Icons.message_rounded;
                  else if (folderName.toLowerCase().contains('music'))
                    folderIcon = Icons.music_note_rounded;

                  return Container(
                    key: _folderKeys[folderName],
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.92),
                          blurRadius: 10,
                          offset: const Offset(-4, -4),
                        ),
                        BoxShadow(
                          color: const Color(0xFFA8A8B8).withOpacity(0.38),
                          blurRadius: 10,
                          offset: const Offset(4, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // ── Folder header ──
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              isExpanded
                                  ? _expandedFolders.remove(folderName)
                                  : _expandedFolders.add(folderName);
                            });
                            if (!isExpanded) _scrollToFolder(folderName);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: accent.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white.withOpacity(0.90),
                                        blurRadius: 6,
                                        offset: const Offset(-2, -2),
                                      ),
                                      BoxShadow(
                                        color: const Color(
                                          0xFFA8A8B8,
                                        ).withOpacity(0.35),
                                        blurRadius: 6,
                                        offset: const Offset(2, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    folderIcon,
                                    color: accent,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        folderName,
                                        style: GoogleFonts.lexend(
                                          color: dark,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${songs.length} songs',
                                        style: GoogleFonts.lexend(
                                          color: muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                AnimatedRotation(
                                  turns: isExpanded ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: muted,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 200),
                          crossFadeState: isExpanded
                              ? CrossFadeState.showFirst
                              : CrossFadeState.showSecond,
                          firstChild: Column(
                            children: [
                              const Divider(
                                color: Color(0xFFD0D0DA),
                                height: 1,
                                indent: 14,
                                endIndent: 14,
                              ),
                              const SizedBox(height: 6),
                              ...songs.map((song) {
                                final isCurrent =
                                    song['audioAsset'] == widget.currentAsset;
                                final showPause = isCurrent && isPlaying;
                                return _songTile(
                                  song: song,
                                  surface: surface,
                                  dark: dark,
                                  muted: muted,
                                  accent: accent,
                                  isCurrent: isCurrent,
                                  showPause: showPause,
                                );
                              }),
                              const SizedBox(height: 6),
                            ],
                          ),
                          secondChild: const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _songTile({
    required Map<String, String> song,
    required Color surface,
    required Color dark,
    required Color muted,
    required Color accent,
    required bool isCurrent,
    required bool showPause,
  }) {
    return _AnimatedSongTile(
      song: song,
      dark: dark,
      muted: muted,
      accent: accent,
      isCurrent: isCurrent,
      showPause: showPause,
      onTap: () => _handleSongTap(song),
    );
  }
}

// ── Animated tile — scales down on tap then back up ──
class _AnimatedSongTile extends StatefulWidget {
  const _AnimatedSongTile({
    required this.song,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.isCurrent,
    required this.showPause,
    required this.onTap,
  });
  final Map<String, String> song;
  final Color dark, muted, accent;
  final bool isCurrent, showPause;
  final VoidCallback onTap;

  @override
  State<_AnimatedSongTile> createState() => _AnimatedSongTileState();
}

class _AnimatedSongTileState extends State<_AnimatedSongTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.96,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(_) => _ctrl.forward();
  void _onTapUp(_) {
    _ctrl.reverse();
    widget.onTap();
  }

  void _onTapCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final dark = widget.dark;
    final muted = widget.muted;
    final isCurrent = widget.isCurrent;
    final showPause = widget.showPause;
    final song = widget.song;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: Row(
            children: [
              // ── Left icon ──
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isCurrent
                      ? Icons.graphic_eq_rounded
                      : Icons.music_note_rounded,
                  color: accent,
                  size: 20,
                ),
              ),

              const SizedBox(width: 10),

              // ── Title ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song['title'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lexend(
                        color: dark,
                        fontSize: 13,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    if (isCurrent)
                      Text(
                        'Now Playing',
                        style: GoogleFonts.lexend(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),

              // ── Play/Pause circle ──
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  showPause ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
