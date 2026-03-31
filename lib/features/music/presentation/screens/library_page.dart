import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:beatrhyz/services/supabase/supabase_library.dart';
import 'package:beatrhyz/services/song_lookup_service.dart';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:beatrhyz/utils/gradient_palette.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    this.isDark = false,
    this.onSongTap,
  });
  final Color surface, dark, muted, accent;
  final bool isDark;
  final void Function(Map<String, String> song, GradientEntry grad)? onSongTap;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  // ── Supabase service instance ──
  final _libraryService = SupabaseLibraryService();

  // ── Supabase counts fetched from DB ──
  int _favCount = 0;
  int _playlistCount = 0;
  int _downloadCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  // Fetch counts from all 3 tables once on page load.
  Future<void> _loadCounts() async {
    try {
      final favs = await _libraryService.fetchFavourites();
      final playlists = await _libraryService.fetchPlaylistSongs();
      final downloads = await _libraryService.fetchDownloads();

      if (mounted) {
        setState(() {
          _favCount = favs.length;
          _playlistCount = playlists.length;
          _downloadCount = downloads.length;
          _loading = false;
        });
      }
      debugPrint(
        '✅ [LibraryPage] Counts loaded — '
        'favs=$_favCount, playlists=$_playlistCount, downloads=$_downloadCount',
      );
    } catch (e) {
      debugPrint('❌ [LibraryPage] Failed to load counts: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<BoxShadow> _neu({double blur = 8, double offset = 3}) {
    if (widget.isDark) return [];
    return [
      BoxShadow(
        color: Colors.white.withOpacity(0.90),
        blurRadius: blur,
        offset: Offset(-offset, -offset),
      ),
      BoxShadow(
        color: const Color(0xFFA8A8B8).withOpacity(0.35),
        blurRadius: blur,
        offset: Offset(offset, offset),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Local provider data (in-memory, existing logic untouched)
    final recents = ref.watch(recentlyPlayedProvider).songs;
    final gradients = GradientPalette.session;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 680),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Library',
            style: GoogleFonts.lexend(
              color: widget.dark,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // ── 4 containers (Favourites + Recently Played + Playlists + Downloads) ──
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.4,
            children: [
              // ── FAVOURITES — count from Supabase ──
              _libCard(
                icon: Icons.favorite_rounded,
                label: 'Favourites',
                count: _loading ? null : _favCount, // null shows shimmer
                color: const Color(0xFFE05C8A),
                onTap: () => _openFavouritesSheet(context, gradients),
              ),

              // ── RECENTLY PLAYED — local provider (unchanged) ──
              _libCard(
                icon: Icons.history_rounded,
                label: 'Recently Played',
                count: recents.length,
                color: const Color(0xFF5E8BFF),
                onTap: () => _openSheet(
                  context,
                  'Recently Played',
                  Icons.history_rounded,
                  const Color(0xFF5E8BFF),
                  recents,
                  gradients,
                ),
              ),

              // ── PLAYLISTS — count from Supabase ──
              _libCard(
                icon: Icons.queue_music_rounded,
                label: 'Playlists',
                count: _loading ? null : _playlistCount,
                color: const Color(0xFF9B6BFF),
                onTap: () => _openPlaylistsPage(context),
              ),

              // ── DOWNLOADS — count from Supabase ──
              _libCard(
                icon: Icons.download_done_rounded,
                label: 'Downloads',
                count: _loading ? null : _downloadCount,
                color: const Color(0xFF2E9E75),
                onTap: () => _openDownloadsSheet(context, gradients),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Card widget
  // ─────────────────────────────────────────────
  Widget _libCard({
    required IconData icon,
    required String label,
    required int? count, // null = loading state
    required Color color,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: widget.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _neu(),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.lexend(
                    color: widget.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                // Show '...' while loading from Supabase.
                Text(
                  count == null ? '...' : '$count items',
                  style: GoogleFonts.lexend(color: widget.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: widget.muted, size: 18),
        ],
      ),
    ),
  );

  // ─────────────────────────────────────────────
  //  Open Favourites sheet — fetches from Supabase
  // ─────────────────────────────────────────────
  void _openFavouritesSheet(
    BuildContext context,
    List<GradientEntry> gradients,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SupabaseSongSheet(
        title: 'Favourites',
        icon: Icons.favorite_rounded,
        iconColor: const Color(0xFFE05C8A),
        fetchSongs: _libraryService.fetchFavourites,
        gradients: gradients,
        dark: widget.dark,
        muted: widget.muted,
        accent: widget.accent,
        surface: widget.surface,
        isDark: widget.isDark,
        onSongTap: widget.onSongTap,
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Open Downloads sheet — fetches from Supabase
  // ─────────────────────────────────────────────
  void _openDownloadsSheet(
    BuildContext context,
    List<GradientEntry> gradients,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SupabaseSongSheet(
        title: 'Downloads',
        icon: Icons.download_done_rounded,
        iconColor: const Color(0xFF2E9E75),
        fetchSongs: _libraryService.fetchDownloads,
        gradients: gradients,
        dark: widget.dark,
        muted: widget.muted,
        accent: widget.accent,
        surface: widget.surface,
        isDark: widget.isDark,
        onSongTap: widget.onSongTap,
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Open local provider sheet (Recently Played — unchanged)
  // ─────────────────────────────────────────────
  void _openSheet(
    BuildContext context,
    String title,
    IconData icon,
    Color iconColor,
    List<SongItem> songs,
    List<GradientEntry> gradients,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SongListSheet(
        title: title,
        icon: icon,
        iconColor: iconColor,
        songs: songs,
        gradients: gradients,
        dark: widget.dark,
        muted: widget.muted,
        accent: widget.accent,
        surface: widget.surface,
        isDark: widget.isDark,
        onSongTap: widget.onSongTap,
      ),
    );
  }

  void _openPlaylistsPage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlaylistsPage(
          surface: widget.surface,
          dark: widget.dark,
          muted: widget.muted,
          accent: widget.accent,
          isDark: widget.isDark,
          onSongTap: widget.onSongTap,
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════
//  Bottom sheet that fetches from Supabase
//  Used for Favourites and Downloads
// ══════════════════════════════════════════
class _SupabaseSongSheet extends StatefulWidget {
  const _SupabaseSongSheet({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.fetchSongs,
    required this.gradients,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.surface,
    required this.isDark,
    this.onSongTap,
  });

  final String title;
  final IconData icon;
  final Color iconColor, dark, muted, accent, surface;
  final bool isDark;
  final Future<List<LibrarySongEntry>> Function() fetchSongs;
  final List<GradientEntry> gradients;
  final void Function(Map<String, String>, GradientEntry)? onSongTap;

  @override
  State<_SupabaseSongSheet> createState() => _SupabaseSongSheetState();
}

class _SupabaseSongSheetState extends State<_SupabaseSongSheet> {
  List<LibrarySongEntry> _songs = [];
  final Map<String, SongItem> _uiResolvedSongs = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final songs = await widget.fetchSongs();
      if (mounted)
        setState(() {
          _songs = songs;
          _loading = false;
        });
      _hydrateUiSongs();
    } catch (e) {
      debugPrint('❌ [SupabaseSongSheet] Failed: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _hydrateUiSongs() async {
    for (final entry in _songs) {
      if (_uiResolvedSongs.containsKey(entry.songName)) continue;
      final resolved = await SongLookupService.resolveByTitle(entry.songName);
      if (!mounted) return;
      if (resolved != null) {
        setState(() {
          _uiResolvedSongs[entry.songName] = resolved;
        });
      }
    }
  }

  Future<Map<String, String>?> _resolvePlayableMap(
    BuildContext context,
    LibrarySongEntry entry,
  ) async {
    if (entry.audioAsset.trim().isNotEmpty) {
      return {
        'title': entry.songName,
        'artist': '',
        'audioAsset': entry.audioAsset,
        'albumArt': entry.albumArt,
      };
    }

    final resolved = await SongLookupService.resolveByTitle(entry.songName);
    if (resolved == null) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to find playable audio for this song.'),
        ),
      );
      return null;
    }
    return resolved.toSongMap();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.92,
      minChildSize: 0.40,
      builder: (_, ctrl) => Column(
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFC0C0CC),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(widget.icon, color: widget.iconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  widget.title,
                  style: GoogleFonts.lexend(
                    color: widget.dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_songs.length} songs',
                  style: GoogleFonts.lexend(color: widget.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                // Loading state
                ? const Center(child: CircularProgressIndicator())
                : _songs.isEmpty
                // Empty state
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(widget.icon, color: widget.muted, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'No songs yet',
                          style: GoogleFonts.lexend(
                            color: widget.muted,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                // Song list — song name from Supabase
                : ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                    itemCount: _songs.length,
                    itemBuilder: (_, i) {
                      final entry = _songs[i];
                      final uiSong = _uiResolvedSongs[entry.songName];
                      final grad = GradientPalette.pick(widget.gradients, i);
                      return GestureDetector(
                        onTap: () async {
                          final playable = await _resolvePlayableMap(
                            context,
                            entry,
                          );
                          if (playable == null) return;
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                          widget.onSongTap?.call(playable, grad);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: grad.gradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: grad.accentColor.withOpacity(0.22),
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: uiSong?.albumArt.isNotEmpty == true
                                    ? Image.network(
                                        uiSong!.albumArt,
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _placeholder(grad),
                                      )
                                    : _placeholder(grad),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.songName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.lexend(
                                        color: grad.textColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      uiSong?.artist ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.lexend(
                                        color: grad.accentColor.withOpacity(
                                          0.75,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.play_arrow_rounded,
                                color: grad.accentColor,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(GradientEntry g) => Container(
    width: 40,
    height: 40,
    color: g.accentColor.withOpacity(0.12),
    child: Icon(Icons.music_note_rounded, color: g.accentColor, size: 18),
  );
}

// ══════════════════════════════════════════
//  Original local-provider sheet
//  (Used for Recently Played — unchanged)
// ══════════════════════════════════════════
class _SongListSheet extends StatelessWidget {
  const _SongListSheet({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.songs,
    required this.gradients,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.surface,
    required this.isDark,
    this.onSongTap,
  });
  final String title;
  final IconData icon;
  final Color iconColor, dark, muted, accent, surface;
  final bool isDark;
  final List<SongItem> songs;
  final List<GradientEntry> gradients;
  final void Function(Map<String, String>, GradientEntry)? onSongTap;

  Future<Map<String, String>?> _resolvePlayableMap(
    BuildContext context,
    SongItem song,
  ) async {
    if (song.audioAsset.trim().isNotEmpty) {
      return song.toSongMap();
    }

    final resolved = await SongLookupService.resolveByTitle(song.title);
    if (resolved == null) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to find playable audio for this song.'),
        ),
      );
      return null;
    }
    return resolved.toSongMap();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.92,
      minChildSize: 0.40,
      builder: (_, ctrl) => Column(
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFC0C0CC),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.lexend(
                    color: dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${songs.length} songs',
                  style: GoogleFonts.lexend(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: songs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: muted, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          'No songs yet',
                          style: GoogleFonts.lexend(color: muted, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                    itemCount: songs.length,
                    itemBuilder: (_, i) {
                      final s = songs[i];
                      final grad = GradientPalette.pick(gradients, i);
                      return GestureDetector(
                        onTap: () async {
                          final playable = await _resolvePlayableMap(
                            context,
                            s,
                          );
                          if (playable == null) return;
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                          onSongTap?.call(playable, grad);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: grad.gradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: grad.accentColor.withOpacity(0.22),
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: s.albumArt.isNotEmpty
                                    ? Image.network(
                                        s.albumArt,
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _placeholder(grad),
                                      )
                                    : _placeholder(grad),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.lexend(
                                        color: grad.textColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.lexend(
                                        color: grad.accentColor.withOpacity(
                                          0.75,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.play_arrow_rounded,
                                color: grad.accentColor,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(GradientEntry g) => Container(
    width: 40,
    height: 40,
    color: g.accentColor.withOpacity(0.12),
    child: Icon(Icons.music_note_rounded, color: g.accentColor, size: 18),
  );
}

// ══════════════════════════════════════════
//  PLAYLISTS PAGE — unchanged from original
// ══════════════════════════════════════════
class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    this.isDark = false,
    this.onSongTap,
  });
  final Color surface, dark, muted, accent;
  final bool isDark;
  final void Function(Map<String, String>, GradientEntry)? onSongTap;

  List<BoxShadow> _neu() {
    if (isDark) return [];
    return [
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
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = ref.watch(playlistsProvider);
    final playlists = provider.playlists;
    final gradients = GradientPalette.session;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF12121A)
          : const Color(0xFFE8E8EE),
      appBar: AppBar(
        backgroundColor: isDark
            ? const Color(0xFF12121A)
            : const Color(0xFFE8E8EE),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1C1C28) : Colors.white,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: _neu(),
                ),
                child: Icon(Icons.arrow_back_rounded, color: dark, size: 18),
              ),
            ),
            const Spacer(),
            Text(
              'Playlists',
              style: GoogleFonts.lexend(
                color: dark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.0,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _showCreateDialog(context, provider),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.add_rounded, color: accent, size: 20),
              ),
            ),
          ],
        ),
      ),
      body: playlists.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.queue_music_rounded, color: muted, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'No playlists yet',
                    style: GoogleFonts.lexend(
                      color: dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap + to create one',
                    style: GoogleFonts.lexend(color: muted, fontSize: 13),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
              itemCount: playlists.length,
              itemBuilder: (_, i) {
                final pl = playlists[i];
                final grad = GradientPalette.pick(gradients, i);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _neu(),
                  ),
                  child: ListTile(
                    onTap: () => _openPlaylist(context, i, pl, gradients),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: grad.accentColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.queue_music_rounded,
                        color: grad.accentColor,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      pl.name,
                      style: GoogleFonts.lexend(
                        color: dark,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${pl.songs.length} songs',
                      style: GoogleFonts.lexend(color: muted, fontSize: 11),
                    ),
                    trailing: PopupMenuButton<String>(
                      color: surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      icon: Icon(Icons.more_vert_rounded, color: muted),
                      onSelected: (val) {
                        if (val == 'rename')
                          _showRenameDialog(context, provider, i, pl.name);
                        if (val == 'delete') provider.deletePlaylist(i);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'rename',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded, color: accent, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                'Rename',
                                style: GoogleFonts.lexend(
                                  color: dark,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFE05C5C),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Delete',
                                style: GoogleFonts.lexend(
                                  color: const Color(0xFFE05C5C),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _openPlaylist(
    BuildContext context,
    int idx,
    Playlist pl,
    List<GradientEntry> gradients,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SongListSheet(
        title: pl.name,
        icon: Icons.queue_music_rounded,
        iconColor: accent,
        songs: pl.songs,
        gradients: gradients,
        dark: dark,
        muted: muted,
        accent: accent,
        surface: surface,
        isDark: isDark,
        onSongTap: onSongTap,
      ),
    );
  }

  void _showCreateDialog(BuildContext context, PlaylistsProvider provider) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'New Playlist',
          style: GoogleFonts.lexend(color: dark, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: GoogleFonts.lexend(color: dark),
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: GoogleFonts.lexend(color: muted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent.withOpacity(0.40)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: muted)),
          ),
          TextButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                provider.createPlaylist(name);
                Navigator.pop(context);
              }
            },
            child: Text(
              'Create',
              style: GoogleFonts.lexend(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(
    BuildContext context,
    PlaylistsProvider provider,
    int idx,
    String current,
  ) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Rename Playlist',
          style: GoogleFonts.lexend(color: dark, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: GoogleFonts.lexend(color: dark),
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: GoogleFonts.lexend(color: muted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent.withOpacity(0.40)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: muted)),
          ),
          TextButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                provider.renamePlaylist(idx, name);
                Navigator.pop(context);
              }
            },
            child: Text(
              'Save',
              style: GoogleFonts.lexend(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
