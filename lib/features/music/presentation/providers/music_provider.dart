// ─────────────────────────────────────────────────────
// music_providers.dart — Favourites, Recently Played,
//                        Playlists, Downloads
//
// ✅ Full Supabase migration — per-user, cross-device
//    SharedPreferences completely removed.
//    Each user's data is isolated by beatrhyz_id.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─────────────────────────────────────────────────────
//  SongItem model (unchanged — UI depends on this)
// ─────────────────────────────────────────────────────
class SongItem {
  final String title;
  final String artist;
  final String audioAsset;
  final String albumArt;

  const SongItem({
    required this.title,
    required this.artist,
    required this.audioAsset,
    required this.albumArt,
  });

  Map<String, String> toSongMap() => {
    'title': title,
    'artist': artist,
    'audioAsset': audioAsset,
    'albumArt': albumArt,
  };

  factory SongItem.fromMap(Map<String, dynamic> m) => SongItem(
    title: m['title'] as String? ?? '',
    artist: m['artist'] as String? ?? '',
    audioAsset: m['audioAsset'] as String? ?? '',
    albumArt: m['albumArt'] as String? ?? '',
  );

  @override
  bool operator ==(Object other) =>
      other is SongItem && other.audioAsset == audioAsset;

  @override
  int get hashCode => audioAsset.hashCode;
}

// ─────────────────────────────────────────────────────
//  PUBLIC: Call this on logout to clear user cache
//  Prevents stale user data when switching accounts
// ─────────────────────────────────────────────────────
void clearUserCache() {
  _UserResolver.clearCache();
}

// ─────────────────────────────────────────────────────
//  Shared helper — resolves current user's beatrhyz_id
//  from user_info table. Same FNV hash as UserInfoService.
// ─────────────────────────────────────────────────────
class _UserResolver {
  static final SupabaseClient _db = Supabase.instance.client;

  // Cache so we don't hit DB on every single operation.
  static String? _cachedBeatrhyzId;
  static String? _cachedEmail;
  static String? _cachedDisplayName;

  /// Returns {beatrhyz_id, email, display_name} for current user.
  /// Falls back to Firebase auth if Supabase session does not exist.
  static Future<Map<String, String>> resolve() async {
    // If cache is warm, return immediately.
    if (_cachedBeatrhyzId != null) {
      return {
        'beatrhyz_id': _cachedBeatrhyzId!,
        'email': _cachedEmail!,
        'display_name': _cachedDisplayName!,
      };
    }

    // Try Supabase auth first.
    var userId = _db.auth.currentSession?.user.id;

    // Fall back to Firebase auth if Supabase session is missing (Firebase-only login).
    if (userId == null || userId.isEmpty) {
      final firebaseUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) {
        throw Exception('No active session. Please log in again.');
      }
      userId = firebaseUser.uid;
    }

    final rowId = _fnvHash(userId);

    final row = await _db
        .from('user_info')
        .select('beatrhyz_id, email, display_name')
        .eq('id', rowId)
        .single();

    _cachedBeatrhyzId = (row['beatrhyz_id'] ?? '').toString();
    _cachedEmail = (row['email'] ?? '').toString();
    _cachedDisplayName = (row['display_name'] ?? '').toString();

    return {
      'beatrhyz_id': _cachedBeatrhyzId!,
      'email': _cachedEmail!,
      'display_name': _cachedDisplayName!,
    };
  }

  /// Call this on logout so next login fetches fresh data.
  static void clearCache() {
    _cachedBeatrhyzId = null;
    _cachedEmail = null;
    _cachedDisplayName = null;
  }

  // FNV-1a 64-bit hash — must match SupabaseUserInfoService._resolveRowId
  static int _fnvHash(String authUserId) {
    final parsed = int.tryParse(authUserId);
    if (parsed != null) return parsed;

    final fnvOffset = BigInt.parse('14695981039346656037');
    final fnvPrime = BigInt.parse('1099511628211');
    final mask64 = (BigInt.one << 64) - BigInt.one;
    final mask63 = (BigInt.one << 63) - BigInt.one;

    var hash = fnvOffset;
    for (final code in authUserId.codeUnits) {
      hash = hash ^ BigInt.from(code);
      hash = (hash * fnvPrime) & mask64;
    }
    final positive = hash & mask63;
    return positive == BigInt.zero ? 1 : positive.toInt();
  }
}

// ══════════════════════════════════════════════════════
// 1. FAVOURITES PROVIDER
//    Table : favourites_table
//    Column: fav_song (song title stored as text)
// ══════════════════════════════════════════════════════
class FavouritesProvider extends ChangeNotifier {
  static const _table = 'favourites_table';
  static const _col = 'fav_song';
  final SupabaseClient _db = Supabase.instance.client;

  // In-memory list — loaded once on init, kept in sync after that.
  List<_FavRow> _rows = [];

  List<SongItem> get songs => _rows
      .map(
        (r) => SongItem(
          title: r.songName,
          artist: '',
          audioAsset: '',
          albumArt: '',
        ),
      )
      .toList();

  FavouritesProvider() {
    // Don't load at startup (before login). Instead, listen for auth changes
    // and load when user is authenticated. This prevents "silent failure"
    // where _load() runs before login and shows 0 items forever.
    _setupAuthListener();
  }

  void _setupAuthListener() {
    // Whenever Firebase auth state changes, reload if user is logged in
    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _load();
      }
    });
  }

  // ── Check if a song is favourited (by title) ──
  bool isFav(String title) => _rows.any((r) => r.songName == title);

  // ── Toggle favourite ──
  Future<void> toggle(SongItem song) async {
    if (isFav(song.title)) {
      await _remove(song.title);
    } else {
      await _add(song);
    }
  }

  Future<void> _add(SongItem song) async {
    try {
      final meta = await _UserResolver.resolve();
      await _db.from(_table).insert({
        'beatrhyz_id': meta['beatrhyz_id'],
        'email': meta['email'],
        'display_name': meta['display_name'],
        _col: song.title,
      });
      // Reload to get the new row id from DB.
      await _load();
      debugPrint('❤️  [FavouritesProvider] Added: ${song.title}');
    } catch (e) {
      debugPrint('❌ [FavouritesProvider] Add failed: $e');
    }
  }

  Future<void> _remove(String title) async {
    try {
      final meta = await _UserResolver.resolve();
      await _db
          .from(_table)
          .delete()
          .eq('beatrhyz_id', meta['beatrhyz_id']!)
          .eq(_col, title);
      _rows.removeWhere((r) => r.songName == title);
      notifyListeners();
      debugPrint('🗑️  [FavouritesProvider] Removed: $title');
    } catch (e) {
      debugPrint('❌ [FavouritesProvider] Remove failed: $e');
    }
  }

  Future<void> _load() async {
    try {
      final meta = await _UserResolver.resolve();
      final rows = await _db
          .from(_table)
          .select()
          .eq('beatrhyz_id', meta['beatrhyz_id']!);

      _rows = rows
          .map<_FavRow>(
            (r) => _FavRow(
              id: r['id'] as int? ?? 0,
              songName: (r[_col] ?? '').toString(),
            ),
          )
          .toList();
      notifyListeners();
      debugPrint('📡 [FavouritesProvider] Loaded ${_rows.length} songs');
    } catch (e) {
      debugPrint('❌ [FavouritesProvider] Load failed: $e');
    }
  }

  // Call this after login to reload fresh data.
  Future<void> reload() => _load();
}

class _FavRow {
  final int id;
  final String songName;
  const _FavRow({required this.id, required this.songName});
}

// ══════════════════════════════════════════════════════
// 2. RECENTLY PLAYED PROVIDER (max 10)
//    Still in-memory only — recently played is
//    session-level, not worth persisting per user.
//    If you want Supabase persistence later, easy to add.
// ══════════════════════════════════════════════════════
class RecentlyPlayedProvider extends ChangeNotifier {
  static const _maxLen = 10;
  final Map<String, List<SongItem>> _songsByUser = {};
  String? _currentUserId;

  RecentlyPlayedProvider() {
    _currentUserId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      _currentUserId = user?.uid;
      notifyListeners();
    });
  }

  List<SongItem> get songs {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return const <SongItem>[];
    return List.unmodifiable(_songsByUser[userId] ?? const <SongItem>[]);
  }

  void add(SongItem song) {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;

    final list = List<SongItem>.from(_songsByUser[userId] ?? const []);
    list.removeWhere((s) => s.audioAsset == song.audioAsset);
    list.insert(0, song);
    if (list.length > _maxLen) {
      _songsByUser[userId] = list.take(_maxLen).toList();
    } else {
      _songsByUser[userId] = list;
    }
    notifyListeners();
  }

  void clear() {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;
    _songsByUser[userId] = [];
    notifyListeners();
  }
}

// ══════════════════════════════════════════════════════
// 3. PLAYLISTS PROVIDER
//    Table : playlist_table
//    Column: playlist_song (song title stored as text)
//    Note  : Each row = one song in a playlist.
//            Playlist "name" is stored alongside each song row.
// ══════════════════════════════════════════════════════

// Playlist model — same shape as before so UI stays unchanged.
class Playlist {
  String name;
  List<SongItem> songs;

  Playlist({required this.name, List<SongItem>? songs}) : songs = songs ?? [];
}

class PlaylistsProvider extends ChangeNotifier {
  static const _table = 'playlist_table';
  static const _colSong = 'playlist_song';
  static const _colPlName = 'playlist_name'; // playlist name column
  final SupabaseClient _db = Supabase.instance.client;

  List<Playlist> _playlists = [];
  List<Playlist> get playlists => List.unmodifiable(_playlists);

  PlaylistsProvider() {
    // Don't load at startup (before login). Instead, listen for auth changes
    // and load when user is authenticated. This prevents "silent failure"
    // where _load() runs before login and shows 0 items forever.
    _setupAuthListener();
  }

  void _setupAuthListener() {
    // Whenever Firebase auth state changes, reload if user is logged in
    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _load();
      }
    });
  }

  // ── Create a new empty playlist ──
  Future<void> createPlaylist(String name) async {
    // Just add locally — rows are inserted when songs are added.
    _playlists.add(Playlist(name: name));
    notifyListeners();
    debugPrint('🎵 [PlaylistsProvider] Created playlist: $name');
  }

  // ── Delete playlist — remove all its rows from DB ──
  Future<void> deletePlaylist(int index) async {
    final pl = _playlists[index];
    try {
      final meta = await _UserResolver.resolve();
      await _db
          .from(_table)
          .delete()
          .eq('beatrhyz_id', meta['beatrhyz_id']!)
          .eq(_colPlName, pl.name);
      _playlists.removeAt(index);
      notifyListeners();
      debugPrint('🗑️  [PlaylistsProvider] Deleted playlist: ${pl.name}');
    } catch (e) {
      debugPrint('❌ [PlaylistsProvider] Delete failed: $e');
    }
  }

  // ── Add song to playlist ──
  Future<void> addSong(int playlistIndex, SongItem song) async {
    final pl = _playlists[playlistIndex];
    if (pl.songs.any((s) => s.audioAsset == song.audioAsset)) return;

    try {
      final meta = await _UserResolver.resolve();
      await _db.from(_table).insert({
        'beatrhyz_id': meta['beatrhyz_id'],
        'email': meta['email'],
        'display_name': meta['display_name'],
        _colPlName: pl.name,
        _colSong: song.title,
      });
      pl.songs.add(song);
      notifyListeners();
      debugPrint('➕ [PlaylistsProvider] Added ${song.title} to ${pl.name}');
    } catch (e) {
      debugPrint('❌ [PlaylistsProvider] AddSong failed: $e');
    }
  }

  // ── Remove one song from playlist ──
  Future<void> removeSong(int playlistIndex, String audioAsset) async {
    final pl = _playlists[playlistIndex];
    final song = pl.songs.firstWhere(
      (s) => s.audioAsset == audioAsset,
      orElse: () =>
          const SongItem(title: '', artist: '', audioAsset: '', albumArt: ''),
    );
    if (song.title.isEmpty) return;

    try {
      final meta = await _UserResolver.resolve();
      await _db
          .from(_table)
          .delete()
          .eq('beatrhyz_id', meta['beatrhyz_id']!)
          .eq(_colPlName, pl.name)
          .eq(_colSong, song.title);
      pl.songs.removeWhere((s) => s.audioAsset == audioAsset);
      notifyListeners();
    } catch (e) {
      debugPrint('❌ [PlaylistsProvider] RemoveSong failed: $e');
    }
  }

  // ── Rename playlist — update all matching rows ──
  Future<void> renamePlaylist(int index, String newName) async {
    final pl = _playlists[index];
    try {
      final meta = await _UserResolver.resolve();
      await _db
          .from(_table)
          .update({_colPlName: newName})
          .eq('beatrhyz_id', meta['beatrhyz_id']!)
          .eq(_colPlName, pl.name);
      _playlists[index].name = newName;
      notifyListeners();
      debugPrint('✏️  [PlaylistsProvider] Renamed to: $newName');
    } catch (e) {
      debugPrint('❌ [PlaylistsProvider] Rename failed: $e');
    }
  }

  // ── Load all playlists for current user ──
  Future<void> _load() async {
    try {
      final meta = await _UserResolver.resolve();
      final rows = await _db
          .from(_table)
          .select()
          .eq('beatrhyz_id', meta['beatrhyz_id']!);

      // Group rows by playlist_name.
      final Map<String, List<SongItem>> grouped = {};
      for (final row in rows) {
        final plName = (row[_colPlName] ?? '').toString();
        final song = (row[_colSong] ?? '').toString();
        grouped.putIfAbsent(plName, () => []);
        if (song.isNotEmpty) {
          grouped[plName]!.add(
            SongItem(title: song, artist: '', audioAsset: '', albumArt: ''),
          );
        }
      }

      _playlists = grouped.entries
          .map((e) => Playlist(name: e.key, songs: e.value))
          .toList();
      notifyListeners();
      debugPrint(
        '📡 [PlaylistsProvider] Loaded ${_playlists.length} playlists',
      );
    } catch (e) {
      debugPrint('❌ [PlaylistsProvider] Load failed: $e');
    }
  }

  Future<void> reload() => _load();
}

// ══════════════════════════════════════════════════════
// 4. DOWNLOADS PROVIDER
//    Table : downloads_table
//    Column: downloaded_song (song title stored as text)
// ══════════════════════════════════════════════════════
class DownloadsProvider extends ChangeNotifier {
  static const _table = 'downloads_table';
  static const _col = 'downloaded_song';
  final SupabaseClient _db = Supabase.instance.client;

  List<_DownloadRow> _rows = [];

  List<SongItem> get songs => _rows
      .map(
        (r) => SongItem(
          title: r.songName,
          artist: '',
          audioAsset: '',
          albumArt: '',
        ),
      )
      .toList();

  DownloadsProvider() {
    // Don't load at startup (before login). Instead, listen for auth changes
    // and load when user is authenticated. This prevents "silent failure"
    // where _load() runs before login and shows 0 items forever.
    _setupAuthListener();
  }

  void _setupAuthListener() {
    // Whenever Firebase auth state changes, reload if user is logged in
    firebase_auth.FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _load();
      }
    });
  }

  bool isDownloaded(String title) => _rows.any((r) => r.songName == title);

  Future<void> add(SongItem song) async {
    if (isDownloaded(song.title)) return;
    try {
      final meta = await _UserResolver.resolve();
      await _db.from(_table).insert({
        'beatrhyz_id': meta['beatrhyz_id'],
        'email': meta['email'],
        'display_name': meta['display_name'],
        _col: song.title,
      });
      await _load();
      debugPrint('⬇️  [DownloadsProvider] Added: ${song.title}');
    } catch (e) {
      debugPrint('❌ [DownloadsProvider] Add failed: $e');
    }
  }

  Future<void> remove(String title) async {
    try {
      final meta = await _UserResolver.resolve();
      await _db
          .from(_table)
          .delete()
          .eq('beatrhyz_id', meta['beatrhyz_id']!)
          .eq(_col, title);
      _rows.removeWhere((r) => r.songName == title);
      notifyListeners();
      debugPrint('🗑️  [DownloadsProvider] Removed: $title');
    } catch (e) {
      debugPrint('❌ [DownloadsProvider] Remove failed: $e');
    }
  }

  Future<void> _load() async {
    try {
      final meta = await _UserResolver.resolve();
      final rows = await _db
          .from(_table)
          .select()
          .eq('beatrhyz_id', meta['beatrhyz_id']!);

      _rows = rows
          .map<_DownloadRow>(
            (r) => _DownloadRow(
              id: r['id'] as int? ?? 0,
              songName: (r[_col] ?? '').toString(),
            ),
          )
          .toList();
      notifyListeners();
      debugPrint('📡 [DownloadsProvider] Loaded ${_rows.length} songs');
    } catch (e) {
      debugPrint('❌ [DownloadsProvider] Load failed: $e');
    }
  }

  Future<void> reload() => _load();
}

class _DownloadRow {
  final int id;
  final String songName;
  const _DownloadRow({required this.id, required this.songName});
}

final favouritesProvider = ChangeNotifierProvider<FavouritesProvider>((ref) {
  return FavouritesProvider();
});

final recentlyPlayedProvider = ChangeNotifierProvider<RecentlyPlayedProvider>((
  ref,
) {
  return RecentlyPlayedProvider();
});

final playlistsProvider = ChangeNotifierProvider<PlaylistsProvider>((ref) {
  return PlaylistsProvider();
});

final downloadsProvider = ChangeNotifierProvider<DownloadsProvider>((ref) {
  return DownloadsProvider();
});
