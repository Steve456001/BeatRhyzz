import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Handles all Supabase storage operations for profile avatars.
///
/// This keeps upload logic outside UI pages so pages stay focused on UI.
class SupabaseAvatarService {
  SupabaseAvatarService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Uploads a new avatar, deletes old one from storage, and returns public URL.
  ///
  /// Pass [oldAvatarUrl] to auto-delete the previous file from Supabase storage.
  Future<String> uploadAvatar({
    required File file,
    String bucket = 'images',
    String folder = 'uploads',
    String? oldAvatarUrl, // ✅ ADDED: old URL passed in → delete before upload.
  }) async {
    // ✅ ADDED: Delete old avatar from storage if URL is provided.
    if (oldAvatarUrl != null && oldAvatarUrl.trim().isNotEmpty) {
      await _deleteOldAvatar(
        oldUrl: oldAvatarUrl,
        bucket: bucket,
      );
    }

    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final objectPath = '$folder/$fileName';

    debugPrint('☁️ [SupabaseAvatarService] Upload started: $objectPath');

    await _client.storage
        .from(bucket)
        .upload(
          objectPath,
          file,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    final publicUrl = _client.storage.from(bucket).getPublicUrl(objectPath);
    debugPrint('✅ [SupabaseAvatarService] Upload success: $publicUrl');
    return publicUrl;
  }

  /// Extracts object path from public URL and deletes the file from storage.
  ///
  /// Example URL:
  /// https://xyz.supabase.co/storage/v1/object/public/images/uploads/123.jpg
  /// Extracted path → uploads/123.jpg
  Future<void> _deleteOldAvatar({
    required String oldUrl,
    required String bucket,
  }) async {
    try {
      // Split URL by bucket name to get object path after bucket.
      // Example: ...public/images/uploads/123.jpg → uploads/123.jpg
      final marker = '/object/public/$bucket/';
      final index = oldUrl.indexOf(marker);
      if (index == -1) {
        debugPrint(
          '⚠️ [SupabaseAvatarService] Could not parse old URL, skipping delete',
        );
        return;
      }

      // Extract just the object path inside the bucket.
      final objectPath = oldUrl.substring(index + marker.length);
      debugPrint(
        '🗑️ [SupabaseAvatarService] Deleting old avatar: $objectPath',
      );

      await _client.storage.from(bucket).remove([objectPath]);
      debugPrint('✅ [SupabaseAvatarService] Old avatar deleted successfully');
    } catch (e) {
      // Log but don't crash — old file delete failure should not block upload.
      debugPrint('⚠️ [SupabaseAvatarService] Old avatar delete failed: $e');
    }
  }
}