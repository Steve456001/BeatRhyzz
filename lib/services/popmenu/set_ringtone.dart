import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

// ─────────────────────────────────────────────
// SetRingtoneService
// ─────────────────────────────────────────────
class SetRingtoneService {
  // ── Platform channel — talks to Android ──
  static const _channel = MethodChannel('com.example.beatrhyz/ringtone');

  static Future<void> setRingtone({
    required BuildContext context,
    required String audioAsset,
    required String title,
    required Color accentColor,
  }) async {
    // ── 1. Get file path ──
    String filePath;
    try {
      filePath = await _getFilePath(audioAsset, title, context, accentColor);
    } catch (e) {
      _snack(
        context,
        'Failed to prepare audio file',
        accentColor,
        isError: true,
      );
      return;
    }
    if (filePath.isEmpty) return;

    // ── 2. Request WRITE_SETTINGS permission (needed to set ringtone) ──
    await Permission.manageExternalStorage.request();
    // WRITE_SETTINGS is special — check via platform channel
    final bool canWrite =
        await _channel.invokeMethod<bool>('canWriteSettings') ?? false;

    if (!canWrite) {
      // Open system settings for user to grant
      await _channel.invokeMethod('openWriteSettingsPage');
      _snack(
        context,
        'Please allow "Modify system settings", then try again',
        accentColor,
      );
      return;
    }

    // ── 3. Set ringtone via platform channel ──
    _snack(
      context,
      'Setting ringtone...',
      accentColor,
      duration: const Duration(seconds: 10),
      loading: true,
    );
    try {
      final bool ok =
          await _channel.invokeMethod<bool>('setRingtone', {
            'filePath': filePath,
            'title': title,
          }) ??
          false;

      if (ok) {
        _snack(context, '🔔 "$title" set as ringtone!', accentColor);
      } else {
        _snack(
          context,
          'Could not set ringtone. Try again.',
          accentColor,
          isError: true,
        );
      }
    } on PlatformException catch (e) {
      debugPrint('❌ [Ringtone] $e');
      _snack(context, 'Error: ${e.message}', accentColor, isError: true);
    }
  }

  // ── Get or download file ──
  static Future<String> _getFilePath(
    String audioAsset,
    String title,
    BuildContext context,
    Color accentColor,
  ) async {
    // Local file — use directly
    if (audioAsset.startsWith('/storage/') ||
        audioAsset.startsWith('/sdcard/')) {
      return audioAsset;
    }

    // Online URL — download to cache
    if (audioAsset.startsWith('http')) {
      _snack(
        context,
        'Downloading for ringtone...',
        accentColor,
        duration: const Duration(seconds: 30),
        loading: true,
      );
      final res = await http
          .get(Uri.parse(audioAsset))
          .timeout(const Duration(minutes: 3));
      if (res.statusCode != 200) throw Exception('Download failed');

      final dir = await getTemporaryDirectory();
      final safe = title
          .replaceAll(RegExp(r'[^\w\s]'), '')
          .trim()
          .replaceAll(' ', '_');
      final file = File('${dir.path}/${safe}_ringtone.mp3');
      await file.writeAsBytes(res.bodyBytes);
      return file.path;
    }

    throw Exception('Unsupported asset type');
  }

  static void _snack(
    BuildContext context,
    String message,
    Color accentColor, {
    bool isError = false,
    bool loading = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              if (loading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : Icons.notifications_active_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: GoogleFonts.lexend(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: isError ? const Color(0xFFE05C5C) : accentColor,
          duration: duration,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        ),
      );
  }
}
