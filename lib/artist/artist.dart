import 'dart:convert';
import 'package:beatrhyz/core/app_config.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:http/http.dart' as http;
import 'package:beatrhyz/utils/gradient_palette.dart';
import 'package:beatrhyz/bottomsheet/discover_page.dart';

class ArtistPage extends StatefulWidget {
  const ArtistPage({
    super.key,
    required this.artistName,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.onSongTap,
    required this.player,
    required this.currentAsset,
    this.heroArtwork,
  });

  final String artistName;
  final Color surface, dark, muted, accent;
  final void Function(
    Map<String, String> song,
    GradientEntry grad,
    List<Map<String, String>> queue,
    List<GradientEntry> queueGrads,
  )
  onSongTap;
  final AudioPlayer player;
  final String currentAsset;
  final String? heroArtwork;

  @override
  State<ArtistPage> createState() => _ArtistPageState();
}

class _ArtistPageState extends State<ArtistPage> {
  late final List<GradientEntry> _gradients;
  List<OnlineSong> _songs = [];
  bool _loading = true;

  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);

  @override
  void initState() {
    super.initState();
    _gradients = GradientPalette.session;
    _fetchArtistSongs();
  }

  Future<void> _fetchArtistSongs() async {
    setState(() {
      _loading = true;
      _songs = [];
    });

    final seen = <String>{};
    final merged = <OnlineSong>[];

    final firstPage = await Future.wait([
      _searchSongs(widget.artistName, limit: 50, page: 1),
      _searchSongs('${widget.artistName} songs', limit: 50, page: 1),
      _searchSongs('${widget.artistName} tamil', limit: 50, page: 1),
      _searchSongs('${widget.artistName} new songs', limit: 50, page: 1),
    ]);
    for (final list in firstPage) {
      for (final s in list) {
        if (seen.add(s.audioUrl)) merged.add(s);
      }
    }
    if (mounted) setState(() => _songs = List.from(merged));

    int page = 2;
    while (page <= 10) {
      final more = await _searchSongs(widget.artistName, limit: 50, page: page);
      if (more.isEmpty) break;
      bool addedAny = false;
      for (final s in more) {
        if (seen.add(s.audioUrl)) {
          merged.add(s);
          addedAny = true;
        }
      }
      if (!addedAny) break;
      if (mounted) setState(() => _songs = List.from(merged));
      page++;
    }

    if (!mounted) return;
    setState(() {
      _songs = merged;
      _loading = false;
    });
  }

  Future<List<OnlineSong>> _searchSongs(
    String query, {
    int limit = 50,
    int page = 1,
  }) async {
    try {
      final uri = AppConfig.jiosaavnSearchSongsUri({
        'query': query,
        'limit': '$limit',
        'page': '$page',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return [];
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final results = body['data']?['results'] as List<dynamic>? ?? [];
      return results
          .map((j) => OnlineSong.fromJson(j as Map<String, dynamic>))
          .whereType<OnlineSong>()
          .toList();
    } catch (e) {
      debugPrint('❌ [ArtistPage] fetch error: $e');
      return [];
    }
  }

  static const _langOrder = [
    'Tamil',
    'Hindi',
    'Telugu',
    'Malayalam',
    'Kannada',
    'Punjabi',
    'Bengali',
    'Marathi',
    'English',
    'Other',
  ];

  Map<String, List<OnlineSong>> get _grouped {
    final Map<String, List<OnlineSong>> groups = {};
    groups['All Songs'] = List.from(_songs);
    for (final s in _songs) {
      final lang = s.language.isEmpty ? 'Other' : s.language;
      groups.putIfAbsent(lang, () => []).add(s);
    }
    if (groups.length == 2) groups.remove('All Songs');
    return groups;
  }

  final Set<String> _expandedFolders = {};

  Border _border(GradientEntry g) =>
      Border.all(color: g.accentColor.withOpacity(0.22), width: 1.0);

  // ── Tap song: queue = that folder's songs in order ──
  void _tapSong(
    OnlineSong song,
    GradientEntry grad,
    List<OnlineSong> folderSongs, // ← folder-specific queue
    int folderBaseIdx, // ← gradient offset for this folder
  ) {
    final allGrads = folderSongs
        .asMap()
        .entries
        .map((e) => GradientPalette.pick(_gradients, folderBaseIdx + e.key))
        .toList();
    // Find tapped song index inside folder
    final songIdx = folderSongs.indexWhere((s) => s.audioUrl == song.audioUrl);
    Navigator.pop(context);
    widget.onSongTap(
      song.toSongMap(),
      grad,
      folderSongs.map((s) => s.toSongMap()).toList(),
      allGrads,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _loading && _songs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: widget.accent),
                          const SizedBox(height: 14),
                          Text(
                            'Loading songs...',
                            style: GoogleFonts.lexend(
                              color: widget.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _songs.isEmpty
                  ? _emptyState()
                  : RefreshIndicator(
                      color: widget.accent,
                      onRefresh: _fetchArtistSongs,
                      child: _buildGroupedList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupedList() {
    final grouped = _grouped;

    final keys = grouped.keys.toList()
      ..sort((a, b) {
        if (a == 'All Songs') return -1;
        if (b == 'All Songs') return 1;
        final ai = _langOrder.indexOf(a);
        final bi = _langOrder.indexOf(b);
        if (ai == -1 && bi == -1) return a.compareTo(b);
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      });

    return StreamBuilder<bool>(
      stream: widget.player.playingStream,
      builder: (_, snap) {
        final isPlaying = snap.data ?? false;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: keys.length,
          itemBuilder: (_, fi) {
            final folderName = keys[fi];
            final songs = grouped[folderName]!;
            final isExpanded = _expandedFolders.contains(folderName);
            final grad = GradientPalette.pick(_gradients, fi);

            return _languageFolder(
              folderName: folderName,
              songs: songs,
              grad: grad,
              isExpanded: isExpanded,
              isPlaying: isPlaying,
              folderIndex: fi,
            );
          },
        );
      },
    );
  }

  Widget _languageFolder({
    required String folderName,
    required List<OnlineSong> songs,
    required GradientEntry grad,
    required bool isExpanded,
    required bool isPlaying,
    required int folderIndex,
  }) {
    final g = grad;

    IconData folderIcon = Icons.folder_rounded;
    if (folderName == 'All Songs')
      folderIcon = Icons.library_music_rounded;
    else if (folderName == 'Tamil')
      folderIcon = Icons.music_note_rounded;
    else if (folderName == 'Hindi')
      folderIcon = Icons.queue_music_rounded;
    else if (folderName == 'Telugu')
      folderIcon = Icons.audiotrack_rounded;
    else if (folderName == 'English')
      folderIcon = Icons.headphones_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          const BoxShadow(
            color: Colors.white,
            blurRadius: 10,
            offset: Offset(-4, -4),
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
          // ── Folder header — tap to expand/collapse ──
          GestureDetector(
            onTap: () => setState(() {
              isExpanded
                  ? _expandedFolders.remove(folderName)
                  : _expandedFolders.add(folderName);
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        const BoxShadow(
                          color: Colors.white,
                          blurRadius: 6,
                          offset: Offset(-2, -2),
                        ),
                        BoxShadow(
                          color: const Color(0xFFA8A8B8).withOpacity(0.35),
                          blurRadius: 6,
                          offset: const Offset(2, 2),
                        ),
                      ],
                    ),
                    child: Icon(folderIcon, color: widget.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          folderName,
                          style: GoogleFonts.lexend(
                            color: widget.dark,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${songs.length} songs',
                          style: GoogleFonts.lexend(
                            color: widget.muted,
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
                      color: widget.muted,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Songs inside folder ──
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
                ...songs.asMap().entries.map((e) {
                  // gradient index offset = folderIndex * 100 + song index
                  // keeps colors stable per folder
                  final gradIdx = folderIndex * 100 + e.key;
                  final sg = GradientPalette.pick(_gradients, gradIdx);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: _songTile(
                      e.value,
                      sg,
                      isPlaying,
                      songs, // ← pass this folder's song list
                      gradIdx, // ← gradient base for this song
                      folderIndex * 100, // ← folder gradient base
                    ),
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
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 16),
      decoration: BoxDecoration(
        color: _surface,
        boxShadow: [
          const BoxShadow(
            color: Colors.white,
            blurRadius: 8,
            offset: Offset(-3, -3),
          ),
          BoxShadow(
            color: const Color(0xFFA8A8B8).withOpacity(0.30),
            blurRadius: 8,
            offset: const Offset(3, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      const BoxShadow(
                        color: Colors.white,
                        blurRadius: 6,
                        offset: Offset(-3, -3),
                      ),
                      BoxShadow(
                        color: const Color(0xFFC0C0CC).withOpacity(0.65),
                        blurRadius: 6,
                        offset: const Offset(3, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: widget.dark,
                    size: 18,
                  ),
                ),
              ),
              const Spacer(),
              if (_songs.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loading) ...[
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: widget.accent,
                          ),
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        '${_songs.length} songs',
                        style: GoogleFonts.lexend(
                          color: widget.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.accent.withOpacity(0.12),
                  boxShadow: [
                    const BoxShadow(
                      color: Colors.white,
                      blurRadius: 8,
                      offset: Offset(-3, -3),
                    ),
                    BoxShadow(
                      color: const Color(0xFFA8A8B8).withOpacity(0.30),
                      blurRadius: 8,
                      offset: const Offset(3, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: widget.heroArtwork?.isNotEmpty == true
                      ? Image.network(
                          widget.heroArtwork!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _avatarFallback(),
                        )
                      : _avatarFallback(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.artistName,
                      style: GoogleFonts.lexend(
                        color: widget.dark,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Artist',
                      style: GoogleFonts.lexend(
                        color: widget.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Play all — all songs queue ──
              if (_songs.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    final allGrads = _songs
                        .asMap()
                        .entries
                        .map((e) => GradientPalette.pick(_gradients, e.key))
                        .toList();
                    Navigator.pop(context);
                    widget.onSongTap(
                      _songs.first.toSongMap(),
                      allGrads.first,
                      _songs.map((s) => s.toSongMap()).toList(),
                      allGrads,
                    );
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.accent,
                          widget.accent.withOpacity(0.72),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: widget.accent.withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback() => Container(
    color: widget.accent.withOpacity(0.12),
    child: Icon(Icons.person_rounded, color: widget.accent, size: 32),
  );

  Widget _songTile(
    OnlineSong song,
    GradientEntry grad,
    bool globalPlaying,
    List<OnlineSong> folderSongs, // folder queue
    int gradIdx, // this song's gradient index
    int folderBase, // folder gradient base
  ) {
    final g = grad;
    final isThisSong = song.audioUrl == widget.currentAsset;

    return GestureDetector(
      onTap: () => _tapSong(song, grad, folderSongs, folderBase),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: g.gradient,
          borderRadius: BorderRadius.circular(18),
          border: _border(g),
          boxShadow: [
            const BoxShadow(
              color: Colors.white,
              blurRadius: 8,
              offset: Offset(-3, -3),
            ),
            BoxShadow(
              color: g.shadowColor.withOpacity(0.20),
              blurRadius: 8,
              offset: const Offset(3, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: _border(g),
                boxShadow: [
                  BoxShadow(
                    color: g.shadowColor.withOpacity(0.22),
                    blurRadius: 6,
                    offset: const Offset(2, 3),
                  ),
                  const BoxShadow(
                    color: Colors.white,
                    blurRadius: 4,
                    offset: Offset(-2, -2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: song.albumArt.isNotEmpty
                    ? Image.network(
                        song.albumArt,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _artPlaceholder(g),
                      )
                    : _artPlaceholder(g),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lexend(
                      color: g.textColor,
                      fontSize: 13,
                      fontWeight: isThisSong
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.lexend(
                      color: g.accentColor.withOpacity(0.75),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            isThisSong
                ? StreamBuilder<bool>(
                    stream: widget.player.playingStream,
                    builder: (_, snap) {
                      final playing = snap.data ?? false;
                      return _playBtn(
                        g,
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        () => playing
                            ? widget.player.pause()
                            : widget.player.play(),
                      );
                    },
                  )
                : _playBtn(
                    g,
                    Icons.play_arrow_rounded,
                    () => _tapSong(song, grad, folderSongs, folderBase),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _playBtn(GradientEntry g, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [g.accentColor, g.accentColor.withOpacity(0.72)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: g.accentColor.withOpacity(0.50),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: g.shadowColor.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
      );

  Widget _artPlaceholder(GradientEntry g) => Container(
    color: g.accentColor.withOpacity(0.12),
    child: Icon(Icons.music_note_rounded, color: g.accentColor, size: 20),
  );

  Widget _emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off_rounded, color: widget.muted, size: 56),
          const SizedBox(height: 14),
          Text(
            'No songs found',
            style: GoogleFonts.lexend(
              color: widget.dark,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Could not find songs for ${widget.artistName}',
            textAlign: TextAlign.center,
            style: GoogleFonts.lexend(color: widget.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _fetchArtistSongs,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: _surface,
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
                  Icon(Icons.refresh_rounded, color: widget.accent, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Try again',
                    style: GoogleFonts.lexend(
                      color: widget.accent,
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
