import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:supabase_flutter/supabase_flutter.dart';

// This error is used when user session is missing.
class SupabaseAuthSessionException implements Exception {
  const SupabaseAuthSessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

// This error is used when BeatRhyz ID is already taken.
class DuplicateBeatRhyzIdException implements Exception {
  const DuplicateBeatRhyzIdException(this.message);

  final String message;

  @override
  String toString() => message;
}

// This error is used when BeatRhyz ID format is invalid.
class InvalidBeatRhyzIdException implements Exception {
  const InvalidBeatRhyzIdException(this.message);

  final String message;

  @override
  String toString() => message;
}

// This service handles read/write for user_info table.
class SupabaseUserInfoService {
  SupabaseUserInfoService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  // MAIN DB CONNECTION: this service talks to Supabase table `user_info`.
  static const String _tableName = 'user_info';

  static const String _colId = 'id';
  static const String _colDisplayName = 'display_name';
  static const String _colBio = 'bio';
  static const String _colBeatRhyzId = 'beatrhyz_id';
  static const String _colPeakVibeHour = 'peak_vibe_hour';
  static const String _colSoulTrack = 'soul_track';
  static const String _colInstagramId = 'instagram_id';
  static const String _colFacebookId = 'facebook_id';
  static const String _colTelegramId = 'telegram_id';
  static const String _colMoblieNumber = 'moblie_number';
  static const String _colProfile = 'profile';
  // ✅ ADDED: email column constant.
  static const String _colEmail = 'email';

  static final BigInt _fnvOffset = BigInt.parse('14695981039346656037');
  static final BigInt _fnvPrime = BigInt.parse('1099511628211');
  static final BigInt _mask64 = (BigInt.one << 64) - BigInt.one;
  static final BigInt _mask63 = (BigInt.one << 63) - BigInt.one;
  static final RegExp _beatRhyzIdPattern = RegExp(r'^#[a-z0-9_]{3,20}$');

  // Convert database row keys into app keys.
  Map<String, dynamic> _toAppMap(Map<String, dynamic> dbRow) {
    return {
      // Basic user id.
      'id': dbRow[_colId],
      // User display name.
      'display_name': dbRow[_colDisplayName],
      // User bio text.
      'bio': dbRow[_colBio],
      // Alias for soul track.
      'vibe_identity': dbRow[_colSoulTrack],
      // Public BeatRhyz id.
      'beat_rhyz_id': dbRow[_colBeatRhyzId],
      // Preferred active hour.
      'peak_vibe_hour': dbRow[_colPeakVibeHour],
      // Soul track value.
      'soul_track': dbRow[_colSoulTrack],
      // Social ids.
      'instagram_id': dbRow[_colInstagramId],
      'facebook_id': dbRow[_colFacebookId],
      'telegram_id': dbRow[_colTelegramId],
      // Mobile number.
      'moblie_number': dbRow[_colMoblieNumber],
      // Profile image url.
      'profile_url': dbRow[_colProfile],
      // ✅ ADDED: email mapped to app layer.
      'email': dbRow[_colEmail],
    };
  }

  // Get current user id.
  // First try Supabase session.
  // If not found, try Firebase user.
  // If both are missing, throw auth/session error.
  String _requireUserId() {
    // Read user id from Supabase session.
    final supabaseUserId = _client.auth.currentSession?.user.id;
    // If Supabase id exists, use it.
    if (supabaseUserId != null && supabaseUserId.isNotEmpty) {
      debugPrint('🆔 [UserInfoService] Using Supabase auth user id');
      return supabaseUserId;
    }

    // Supabase missing, try Firebase id.
    final firebaseUserId = firebase_auth.FirebaseAuth.instance.currentUser?.uid;
    // If Firebase id exists, use it.
    if (firebaseUserId != null && firebaseUserId.isNotEmpty) {
      debugPrint(
        'ℹ️ [UserInfoService] Supabase session not found, using Firebase user id',
      );
      return firebaseUserId;
    }

    // No valid id found.
    final userId = supabaseUserId;
    // Throw clear message for re-login.
    if (userId == null) {
      throw const SupabaseAuthSessionException(
        'No active user session found. Please log in again.',
      );
    }
    // Return non-null id (safe fallback branch).
    return userId;
  }

  // Convert auth id string to stable positive int id.
  // If id is numeric, use it directly.
  // Else create hash so same input gives same row id.
  int _resolveRowId(String authUserId) {
    // Try direct integer parse.
    final parsed = int.tryParse(authUserId);
    // If parse success, return it.
    if (parsed != null) {
      return parsed;
    }

    // Start FNV hash.
    var hash = _fnvOffset;
    // Hash each character code.
    for (final codeUnit in authUserId.codeUnits) {
      hash = hash ^ BigInt.from(codeUnit);
      hash = (hash * _fnvPrime) & _mask64;
    }

    // Keep hash in positive 63-bit range.
    final positive63Bit = hash & _mask63;
    // Avoid zero id.
    if (positive63Bit == BigInt.zero) {
      return 1;
    }
    debugPrint(
      '🔢 [UserInfoService] Derived deterministic row id from auth id',
    );
    return positive63Bit.toInt();
  }

  String _defaultBeatRhyzIdFromAuth(String authUserId) {
    final cleaned = authUserId.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9_]'),
      '',
    );
    final seed = cleaned.isEmpty ? 'user' : cleaned;
    final suffix = seed.length > 12 ? seed.substring(0, 12) : seed;
    final raw = 'user_$suffix';
    final clipped = raw.length > 20 ? raw.substring(0, 20) : raw;
    return '#$clipped';
  }

  // Convert user input into canonical #id form.
  String normalizeBeatRhyzId(String input) {
    var value = input.trim().toLowerCase();
    if (value.isEmpty) {
      return '';
    }
    if (value.startsWith('@')) {
      value = value.substring(1);
    }
    if (!value.startsWith('#')) {
      value = '#$value';
    }
    return value;
  }

  // Returns null if id is valid, otherwise returns message.
  String? validateBeatRhyzId(String input) {
    final normalized = normalizeBeatRhyzId(input);
    if (normalized.isEmpty) {
      return 'BeatRhyz ID is required';
    }
    if (!_beatRhyzIdPattern.hasMatch(normalized)) {
      return 'Use # followed by 3-20 lowercase letters, numbers, or _';
    }
    return null;
  }

  Future<bool> isBeatRhyzIdAvailable(String input, {int? excludeRowId}) async {
    final normalized = normalizeBeatRhyzId(input);
    final error = validateBeatRhyzId(normalized);
    if (error != null) {
      return false;
    }

    final rows = await _client
        .from(_tableName)
        .select('id')
        .eq(_colBeatRhyzId, normalized)
        .limit(1);

    if (rows.isEmpty) {
      return true;
    }

    if (excludeRowId == null) {
      return false;
    }

    final existingId = int.tryParse((rows.first['id'] ?? '').toString());
    return existingId == excludeRowId;
  }

  Future<bool> isBeatRhyzIdAvailableForCurrentUser(String input) async {
    final authUserId = _requireUserId();
    final rowId = _resolveRowId(authUserId);
    return isBeatRhyzIdAvailable(input, excludeRowId: rowId);
  }

  // Build default values when user row is created first time.
  Map<String, dynamic> _buildDefaultRow({
    required int rowId,
    required String authUserId,
    String? displayName,
    String? bio,
    String? vibeIdentity,
    String? email, // ✅ ADDED: email param in default row builder.
  }) {
    // Take first 8 chars for fallback public id.
    final fallbackBeatRhyzId = _defaultBeatRhyzIdFromAuth(authUserId);
    // Return new row payload.
    return {
      _colId: rowId,
      _colDisplayName: (displayName ?? '').trim(),
      _colBio: (bio ?? '').trim(),
      _colBeatRhyzId: fallbackBeatRhyzId,
      _colPeakVibeHour: 10,
      _colSoulTrack: (vibeIdentity ?? '').trim(),
      _colInstagramId: '',
      _colFacebookId: '',
      _colTelegramId: '',
      _colMoblieNumber: 0,
      _colProfile: '',
      // ✅ ADDED: email stored in default row on first login.
      _colEmail: (email ?? '').trim(),
    };
  }

  // Check whether DB error means duplicate BeatRhyz ID.
  bool _isDuplicateBeatRhyzError(PostgrestException error) {
    // Postgres unique violation code.
    final code = error.code ?? '';
    // Read details and message in lowercase.
    final details = (error.details?.toString() ?? '').toLowerCase();
    final message = error.message.toString().toLowerCase();
    // True only for unique error on beatrhyz_id field.
    return code == '23505' &&
        (details.contains('beatrhyz_id') || message.contains('beatrhyz_id'));
  }

  // Make sure current user has a row.
  // If row exists, return it.
  // If row not exists, create default row and return it.
  Future<Map<String, dynamic>> ensureCurrentUserRowExists({
    String? displayName,
    String? bio,
    String? vibeIdentity,
    String? email, // ✅ ADDED: email parameter accepted from login page.
  }) async {
    // Resolve auth id and stable row id.
    final authUserId = _requireUserId();
    final rowId = _resolveRowId(authUserId);

    debugPrint(
      '🧩 [UserInfoService] Ensuring user row exists for rowId=$rowId',
    );

    // READ CONNECTION LINE:
    // This line reads one row from Supabase `user_info` table.
    final existing = await _client
        .from(_tableName)
        .select()
        .eq(_colId, rowId)
        .maybeSingle(); // READ current user row.

    // If row exists, patch email if empty, then return mapped data.
    if (existing != null) {
      debugPrint('✅ [UserInfoService] Existing row found');
      // ✅ FIXED: patch email on existing row if column is still empty.
      // Handles users who signed up before email column was added.
      if (email != null && email.trim().isNotEmpty) {
        final existingEmail = (existing[_colEmail] ?? '').toString().trim();
        if (existingEmail.isEmpty) {
          await _client
              .from(_tableName)
              .update({_colEmail: email.trim()})
              .eq(_colId, rowId);
          debugPrint('📧 [UserInfoService] Email patched for existing row');
        }
      }
      return _toAppMap(Map<String, dynamic>.from(existing));
    }

    // Build default row for first login.
    final defaultRow = _buildDefaultRow(
      rowId: rowId,
      authUserId: authUserId,
      displayName: displayName,
      bio: bio,
      vibeIdentity: vibeIdentity,
      email: email, // ✅ ADDED: pass email into default row.
    );

    try {
      // Insert first row.
      // WRITE CONNECTION LINE:
      // This line writes a new row into Supabase `user_info` table.
      await _client
          .from(_tableName)
          .insert(defaultRow); // WRITE new row for first login.
      debugPrint('✅ [UserInfoService] Created first user_info row');
    } on PostgrestException catch (error) {
      // Convert duplicate id to custom error.
      if (_isDuplicateBeatRhyzError(error)) {
        throw const DuplicateBeatRhyzIdException(
          'BeatRhyz ID already exists. Please choose another ID.',
        );
      }
      // Ignore generic duplicate race condition on same row.
      if ((error.code ?? '') != '23505') {
        rethrow;
      }
    }

    // READ CONNECTION LINE:
    // This line reads back the row after insert.
    final created = await _client
        .from(_tableName)
        .select()
        .eq(_colId, rowId)
        .single(); // READ back the newly created row.
    debugPrint('📥 [UserInfoService] Inserted row fetched successfully');
    return _toAppMap(Map<String, dynamic>.from(created));
  }

  // Fetch latest user_info row for current user.
  Future<Map<String, dynamic>> fetchCurrentUserInfo() async {
    // Resolve row id from auth id.
    final authUserId = _requireUserId();
    final rowId = _resolveRowId(authUserId);
    // READ CONNECTION LINE:
    // This line reads latest row from Supabase `user_info` table.
    final result = await _client
        .from(_tableName)
        .select()
        .eq(_colId, rowId)
        .single(); // READ latest user info.
    debugPrint('📡 [UserInfoService] Latest user row fetched');
    return _toAppMap(Map<String, dynamic>.from(result));
  }

  // Update only given fields for current user.
  // Null values are ignored.
  Future<Map<String, dynamic>> updateCurrentUserInfo({
    String? displayName,
    String? bio,
    String? vibeIdentity,
    String? beatRhyzId,
    int? peakVibeHour,
    String? soulTrack,
    String? instagramId,
    String? facebookId,
    String? telegramId,
    int? moblieNumber,
    String? profileUrl,
    String? email, // ✅ ADDED: email can also be updated if needed.
  }) async {
    // Resolve row id for current user.
    final authUserId = _requireUserId();
    final rowId = _resolveRowId(authUserId);
    debugPrint('🛠️ [UserInfoService] Update started for rowId=$rowId');

    // Ensure row exists before update.
    await ensureCurrentUserRowExists(
      displayName: displayName,
      bio: bio,
      vibeIdentity: vibeIdentity,
      email: email,
    );

    // Prepare partial update map.
    final updates = <String, dynamic>{};

    // Add only non-null fields.
    if (displayName != null) {
      updates[_colDisplayName] = displayName.trim();
    }
    if (bio != null) {
      updates[_colBio] = bio.trim();
    }
    if (vibeIdentity != null) {
      updates[_colSoulTrack] = vibeIdentity.trim();
    }
    if (beatRhyzId != null) {
      final normalizedBeatRhyzId = normalizeBeatRhyzId(beatRhyzId);
      final validationMessage = validateBeatRhyzId(normalizedBeatRhyzId);
      if (validationMessage != null) {
        throw InvalidBeatRhyzIdException(validationMessage);
      }
      updates[_colBeatRhyzId] = normalizedBeatRhyzId;
    }
    if (peakVibeHour != null) {
      updates[_colPeakVibeHour] = peakVibeHour;
    }
    if (soulTrack != null) {
      updates[_colSoulTrack] = soulTrack.trim();
    }
    if (instagramId != null) {
      updates[_colInstagramId] = instagramId.trim();
    }
    if (facebookId != null) {
      updates[_colFacebookId] = facebookId.trim();
    }
    if (telegramId != null) {
      updates[_colTelegramId] = telegramId.trim();
    }
    if (moblieNumber != null) {
      updates[_colMoblieNumber] = moblieNumber;
    }
    if (profileUrl != null) {
      updates[_colProfile] = profileUrl.trim();
    }
    // ✅ ADDED: update email column if provided.
    if (email != null) {
      updates[_colEmail] = email.trim();
    }

    // If nothing to update, just return current data.
    if (updates.isEmpty) {
      debugPrint(
        'ℹ️ [UserInfoService] No updates provided, returning current row',
      );
      // DELETE is not used in this service.
      return fetchCurrentUserInfo();
    }

    try {
      // Run update and return updated row.
      // UPDATE CONNECTION LINE:
      // This line updates existing row in Supabase `user_info` table.
      final result = await _client
          .from(_tableName)
          .update(updates)
          .eq(_colId, rowId)
          .select()
          .single(); // UPDATE only the fields provided by caller.

      debugPrint('✅ [UserInfoService] Updated user_info row for rowId=$rowId');
      return _toAppMap(Map<String, dynamic>.from(result));
    } on PostgrestException catch (error) {
      // Convert duplicate id DB error into custom error.
      if (_isDuplicateBeatRhyzError(error)) {
        debugPrint('⚠️ [UserInfoService] Duplicate BeatRhyz ID detected');
        throw const DuplicateBeatRhyzIdException(
          'BeatRhyz ID already exists. Please choose another ID.',
        );
      }
      // Keep original DB error for other cases.
      debugPrint('❌ [UserInfoService] Update failed: ${error.message}');
      rethrow;
    }
  }

  // Get user info by display name (for QR profile search).
  // Returns user info if found, null otherwise.
  Future<Map<String, dynamic>?> getUserInfoByDisplayName(
    String displayName,
  ) async {
    try {
      // SEARCH CONNECTION LINE:
      // This line searches for a user by display_name in Supabase `user_info` table.
      final result = await _client
          .from(_tableName)
          .select()
          .eq(_colDisplayName, displayName.trim())
          .limit(1);

      if (result.isEmpty) {
        debugPrint(
          'ℹ️ [UserInfoService] No user found with display name: $displayName',
        );
        return null;
      }

      debugPrint(
        '📡 [UserInfoService] User found by display name: $displayName',
      );
      return _toAppMap(Map<String, dynamic>.from(result.first));
    } on PostgrestException catch (error) {
      debugPrint(
        '❌ [UserInfoService] Search by display name failed: ${error.message}',
      );
      rethrow;
    }
  }
}
