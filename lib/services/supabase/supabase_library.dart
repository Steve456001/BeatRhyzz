import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';

// ─────────────────────────────────────────────────────────────
//  Custom Exceptions
// ─────────────────────────────────────────────────────────────

class LibraryAuthException implements Exception {
  const LibraryAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class LibraryInsertException implements Exception {
  const LibraryInsertException(this.message);
  final String message;
  @override
  String toString() => message;
}

// ─────────────────────────────────────────────────────────────
//  Data model returned to UI
// ─────────────────────────────────────────────────────────────

class LibrarySongEntry {
  const LibrarySongEntry({
    required this.id,
    required this.songName,
    required this.beatrhyzId,
    required this.displayName,
    required this.email,
    this.audioAsset = '',
    this.albumArt = '',
  });

  final int id;
  final String songName;
  final String beatrhyzId;
  final String displayName;
  final String email;
  final String audioAsset;
  final String albumArt;

  @override
  String toString() =>
      'LibrarySongEntry(id=$id, song=$songName, asset=$audioAsset)';
}

// ─────────────────────────────────────────────────────────────
//  SupabaseLibraryService
//  Handles favourites_table, playlist_table, downloads_table
// ─────────────────────────────────────────────────────────────

class SupabaseLibraryService {
  SupabaseLibraryService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // ── Table names ──
  static const String _favTable = 'favourites_table';
  static const String _playlistTable = 'playlist_table';
  static const String _downloadsTable = 'downloads_table';

  // ── Common column names (same in all 3 tables) ──
  static const String _colId = 'id';
  static const String _colEmail = 'email';
  static const String _colBeatrhyzId = 'beatrhyz_id';
  static const String _colDisplayName = 'display_name';

  // ── Song columns (one per table) ──
  static const String _colFavSong = 'fav_song';
  static const String _colPlaylistSong = 'playlist_song';
  static const String _colDownloadedSong = 'downloaded_song';

  // ─────────────────────────────────────────────
  //  Internal helpers
  // ─────────────────────────────────────────────

  /// Reads current user info from user_info table.
  /// Returns map with email, beatrhyz_id, display_name.
  /// Falls back to Firebase auth if Supabase session does not exist.
  Future<Map<String, String>> _fetchUserMeta() async {
    // Ensure user_info row exists before trying to fetch it.
    // This handles race condition where auth listener fires before login flow completes.
    // ensureCurrentUserRowExists() is a no-op if row already exists, so safe to call always.
    final userInfoService = SupabaseUserInfoService(client: _client);
    try {
      await userInfoService.ensureCurrentUserRowExists();
    } catch (e) {
      debugPrint('⚠️  [LibraryService] Could not ensure user row exists: $e');
      // Continue anyway — the row might exist even if this fails
    }

    // Try Supabase auth first.
    var userId = _client.auth.currentSession?.user.id;

    // Fall back to Firebase auth if Supabase session is missing (Firebase-only login).
    if (userId == null || userId.isEmpty) {
      final firebaseUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) {
        throw const LibraryAuthException(
          'No active session. Please log in again.',
        );
      }
      userId = firebaseUser.uid;
      debugPrint(
        '📡 [LibraryService] No Supabase session; using Firebase auth for $userId',
      );
    } else {
      debugPrint('📡 [LibraryService] Fetching user meta for $userId');
    }

    // We resolve row id using the same FNV hash used in SupabaseUserInfoService.
    final rowId = _resolveRowId(userId);

    final row = await _client
        .from('user_info')
        .select('email, beatrhyz_id, display_name')
        .eq('id', rowId)
        .single();

    return {
      'email': (row['email'] ?? '').toString(),
      'beatrhyz_id': (row['beatrhyz_id'] ?? '').toString(),
      'display_name': (row['display_name'] ?? '').toString(),
    };
  }

  /// Same FNV-1a hash that SupabaseUserInfoService uses.
  /// Must stay in sync with that service's _resolveRowId method.
  int _resolveRowId(String authUserId) {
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

  /// Maps a raw DB row + song column name → LibrarySongEntry.
  LibrarySongEntry _toEntry(Map<String, dynamic> row, String songCol) {
    return LibrarySongEntry(
      id: (row[_colId] as int?) ?? 0,
      songName: (row[songCol] ?? '').toString(),
      beatrhyzId: (row[_colBeatrhyzId] ?? '').toString(),
      displayName: (row[_colDisplayName] ?? '').toString(),
      email: (row[_colEmail] ?? '').toString(),
      audioAsset: (row['audio_asset'] ?? '').toString(),
      albumArt: (row['album_art'] ?? '').toString(),
    );
  }

  // ─────────────────────────────────────────────
  //  FAVOURITES
  // ─────────────────────────────────────────────

  /// Fetch all favourite songs for current user.
  Future<List<LibrarySongEntry>> fetchFavourites() async {
    final meta = await _fetchUserMeta();
    debugPrint('❤️  [LibraryService] Fetching favourites');

    // READ: filter by beatrhyz_id so each user gets only their songs.
    final rows = await _client
        .from(_favTable)
        .select()
        .eq(_colBeatrhyzId, meta['beatrhyz_id']!);

    return rows.map<LibrarySongEntry>((r) => _toEntry(r, _colFavSong)).toList();
  }

  /// Add a song to favourites. Song name only — no URL, no file.
  Future<void> addFavourite(String songName) async {
    if (songName.trim().isEmpty) return;
    final meta = await _fetchUserMeta();

    debugPrint('➕ [LibraryService] Adding favourite: $songName');

    // WRITE: insert new row with user meta + song name.
    await _client.from(_favTable).insert({
      _colEmail: meta['email'],
      _colBeatrhyzId: meta['beatrhyz_id'],
      _colDisplayName: meta['display_name'],
      _colFavSong: songName.trim(),
    });
  }

  /// Remove a favourite row by its row id.
  Future<void> removeFavourite(int rowId) async {
    debugPrint('🗑️  [LibraryService] Removing favourite id=$rowId');
    await _client.from(_favTable).delete().eq(_colId, rowId);
  }

  /// Check if a song is already in favourites for current user.
  Future<bool> isFavourite(String songName) async {
    final meta = await _fetchUserMeta();
    final rows = await _client
        .from(_favTable)
        .select(_colId)
        .eq(_colBeatrhyzId, meta['beatrhyz_id']!)
        .eq(_colFavSong, songName.trim());
    return rows.isNotEmpty;
  }

  // ─────────────────────────────────────────────
  //  PLAYLIST
  // ─────────────────────────────────────────────

  /// Fetch all playlist songs for current user.
  Future<List<LibrarySongEntry>> fetchPlaylistSongs() async {
    final meta = await _fetchUserMeta();
    debugPrint('🎵 [LibraryService] Fetching playlist songs');

    final rows = await _client
        .from(_playlistTable)
        .select()
        .eq(_colBeatrhyzId, meta['beatrhyz_id']!);

    return rows
        .map<LibrarySongEntry>((r) => _toEntry(r, _colPlaylistSong))
        .toList();
  }

  /// Add a song to the playlist.
  Future<void> addToPlaylist(String songName) async {
    if (songName.trim().isEmpty) return;
    final meta = await _fetchUserMeta();

    debugPrint('➕ [LibraryService] Adding to playlist: $songName');

    await _client.from(_playlistTable).insert({
      _colEmail: meta['email'],
      _colBeatrhyzId: meta['beatrhyz_id'],
      _colDisplayName: meta['display_name'],
      _colPlaylistSong: songName.trim(),
    });
  }

  /// Remove a playlist song by its row id.
  Future<void> removeFromPlaylist(int rowId) async {
    debugPrint('🗑️  [LibraryService] Removing playlist song id=$rowId');
    await _client.from(_playlistTable).delete().eq(_colId, rowId);
  }

  // ─────────────────────────────────────────────
  //  DOWNLOADS
  // ─────────────────────────────────────────────

  /// Fetch all downloaded songs for current user.
  Future<List<LibrarySongEntry>> fetchDownloads() async {
    final meta = await _fetchUserMeta();
    debugPrint('⬇️  [LibraryService] Fetching downloads');

    final rows = await _client
        .from(_downloadsTable)
        .select()
        .eq(_colBeatrhyzId, meta['beatrhyz_id']!);

    return rows
        .map<LibrarySongEntry>((r) => _toEntry(r, _colDownloadedSong))
        .toList();
  }

  /// Add a downloaded song.
  Future<void> addDownload(String songName) async {
    if (songName.trim().isEmpty) return;
    final meta = await _fetchUserMeta();

    debugPrint('➕ [LibraryService] Adding download: $songName');

    await _client.from(_downloadsTable).insert({
      _colEmail: meta['email'],
      _colBeatrhyzId: meta['beatrhyz_id'],
      _colDisplayName: meta['display_name'],
      _colDownloadedSong: songName.trim(),
    });
  }

  /// Remove a download by its row id.
  Future<void> removeDownload(int rowId) async {
    debugPrint('🗑️  [LibraryService] Removing download id=$rowId');
    await _client.from(_downloadsTable).delete().eq(_colId, rowId);
  }

  /// Check if a song is already downloaded.
  Future<bool> isDownloaded(String songName) async {
    final meta = await _fetchUserMeta();
    final rows = await _client
        .from(_downloadsTable)
        .select(_colId)
        .eq(_colBeatrhyzId, meta['beatrhyz_id']!)
        .eq(_colDownloadedSong, songName.trim());
    return rows.isNotEmpty;
  }
}
