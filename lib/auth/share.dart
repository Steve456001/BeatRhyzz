import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// Call this function when Share button is tapped in ProfilePage.
///
/// Usage in proflie_page.dart:
///   onTap: () => shareProfile(
///     context: context,
///     displayName: _displayName,
///     vibeIdentity: _vibeIdentity,
///     beatRhyzId: _beatRhyzId,
///     profileUrl: _profileUrl,
///   ),
Future<void> shareProfile({
  required BuildContext context,
  required String displayName,
  required String vibeIdentity,
  required String beatRhyzId,
  String? profileUrl,
}) async {
  // Build share text message.
  final String shareText = _buildShareText(
    displayName: displayName,
    vibeIdentity: vibeIdentity,
    beatRhyzId: beatRhyzId,
    profileUrl: profileUrl,
  );

  // Get render box for iPad share sheet anchor (required on iPad, ignored on Android/iPhone).
  final box = context.findRenderObject() as RenderBox?;

  try {
    await Share.share(
      shareText,
      subject: 'BeatRhyz Profile — $displayName',
      sharePositionOrigin: box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null,
    );
  } catch (e) {
    debugPrint('❌ Share failed: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open share sheet.')),
      );
    }
  }
}

/// Builds the share message text.
String _buildShareText({
  required String displayName,
  required String vibeIdentity,
  required String beatRhyzId,
  String? profileUrl,
}) {
  final StringBuffer sb = StringBuffer();
  sb.writeln('🎵 Hey! Check out my BeatRhyz profile!');
  sb.writeln();
  sb.writeln('👤 Name       : $displayName');
  sb.writeln('🎭 Vibe       : $vibeIdentity');
  sb.writeln('🆔 BeatRhyz ID: $beatRhyzId');
  if (profileUrl != null && profileUrl.trim().isNotEmpty) {
    sb.writeln();
    sb.writeln('🔗 Profile Link: $profileUrl');
  }
  sb.writeln();
  sb.writeln('Join me on BeatRhyz — where music meets vibes! 🎧');
  return sb.toString().trim();
}