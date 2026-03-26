import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

class ShareService {

  // ── GitHub Pages redirect URL ──
  static const _base = 'https://steve456001.github.io/beatrhyz';

  static Future<void> shareSong({
    required BuildContext context,
    required String       title,
    required String       artist,
    required String       audioAsset,
    required Color        accentColor,
  }) async {
    try {
      // ── Clean title ──
      final cleanTitle = title
          .replaceAll(RegExp(r'\s*\(From\s+"[^"]*"\)', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s*\(From\s+&quot;[^&]*&quot;\)', caseSensitive: false), '')
          .trim();

      final encodedTitle  = Uri.encodeComponent(cleanTitle);
      final encodedArtist = Uri.encodeComponent(artist);

      // ── https link — works in ALL apps ──
      String shareLink = '$_base?t=$encodedTitle&a=$encodedArtist';
      if (audioAsset.startsWith('http')) {
        shareLink += '&u=${Uri.encodeComponent(audioAsset)}';
      }

      final shareText =
          '🎵 $cleanTitle\n'
          '   $artist\n\n'
          'Tap to listen on Beatrhyz 👇\n'
          '$shareLink';

      await Share.share(shareText, subject: '$cleanTitle — $artist');
    } catch (e) {
      debugPrint('❌ [ShareService] Share failed: $e');
      _showSnack(context, 'Could not share. Try again.', accentColor,
          isError: true);
    }
  }

  static void _showSnack(
    BuildContext context,
    String       message,
    Color        accentColor, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white, size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: GoogleFonts.lexend(
                      color     : Colors.white,
                      fontSize  : 13,
                      fontWeight: FontWeight.w500)),
            ),
          ]),
          backgroundColor: isError ? const Color(0xFFE05C5C) : accentColor,
          duration       : const Duration(seconds: 3),
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          margin         : const EdgeInsets.fromLTRB(16, 0, 16, 12),
        ),
      );
  }
}