import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

// ─────────────────────────────────────────────
// SaveService — call this from anywhere
// ─────────────────────────────────────────────
class SaveService {

  // ── Main entry point ──
  // audioAsset : URL (online) or local asset path
  // title      : song title — used as filename
  // context    : for showing SnackBar
  static Future<void> saveSong({
    required BuildContext context,
    required String       audioAsset,
    required String       title,
    required Color        accentColor,
  }) async {
    // Local asset — already on device, nothing to download
    if (!audioAsset.startsWith('http')) {
      _showSnack(context, '✓ Song is already saved locally', accentColor);
      return;
    }

    // ── Request storage permission (Android 12 and below) ──
    if (Platform.isAndroid) {
      final sdk = await _androidSdkVersion();
      if (sdk <= 32) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          _showSnack(context, 'Storage permission denied', accentColor,
              isError: true);
          return;
        }
      }
    }

    // ── Show downloading snack ──
    _showSnack(context, 'Downloading "$title"...', accentColor,
        duration: const Duration(seconds: 30), id: 'downloading');

    try {
      // ── Download bytes ──
      final response = await http
          .get(Uri.parse(audioAsset))
          .timeout(const Duration(minutes: 3));

      if (response.statusCode != 200) {
        _showSnack(context, 'Download failed (${response.statusCode})',
            accentColor, isError: true);
        return;
      }

      // ── Save to Music folder ──
      final savePath = await _getSavePath(title);
      final file     = File(savePath);
      await file.writeAsBytes(response.bodyBytes);

      _showSnack(context, '✓ Saved to Music/${_sanitize(title)}.mp3',
          accentColor);
    } catch (e) {
      debugPrint('❌ [SaveService] Download failed: $e');
      _showSnack(context, 'Download failed. Check connection.',
          accentColor, isError: true);
    }
  }

  // ── Determine save path ──
  static Future<String> _getSavePath(String title) async {
    final name = _sanitize(title);

    if (Platform.isAndroid) {
      // Try /storage/emulated/0/Music first (visible in Files app)
      final musicDir = Directory('/storage/emulated/0/Music/Beatrhyz');
      if (!await musicDir.exists()) await musicDir.create(recursive: true);
      return '${musicDir.path}/$name.mp3';
    }

    // iOS / fallback — app documents directory
    final dir = await getApplicationDocumentsDirectory();
    final sub = Directory('${dir.path}/Beatrhyz');
    if (!await sub.exists()) await sub.create(recursive: true);
    return '${sub.path}/$name.mp3';
  }

  // ── Sanitize filename ──
  static String _sanitize(String title) =>
      title.replaceAll(RegExp(r'[^\w\s\-]'), '').trim().replaceAll(' ', '_');

  // ── Get Android SDK version ──
  static Future<int> _androidSdkVersion() async {
    try {
      final result = await Process.run('getprop', ['ro.build.version.sdk']);
      return int.tryParse(result.stdout.toString().trim()) ?? 30;
    } catch (_) {
      return 30;
    }
  }

  // ── SnackBar helper ──
  static void _showSnack(
    BuildContext context,
    String       message,
    Color        accentColor, {
    bool     isError  = false,
    Duration duration = const Duration(seconds: 3),
    String?  id,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.download_done_rounded,
              color: Colors.white, size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: GoogleFonts.lexend(
                      color: Colors.white, fontSize: 13,
                      fontWeight: FontWeight.w500)),
            ),
          ]),
          backgroundColor: isError
              ? const Color(0xFFE05C5C)
              : accentColor,
          duration       : duration,
          behavior       : SnackBarBehavior.floating,
          shape          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          margin         : const EdgeInsets.fromLTRB(16, 0, 16, 12),
        ),
      );
  }
}

// ─────────────────────────────────────────────
// SaveButton — drop-in widget (used in 3-dot menu or anywhere)
// ─────────────────────────────────────────────
class SaveButton extends StatefulWidget {
  const SaveButton({
    super.key,
    required this.audioAsset,
    required this.title,
    required this.accentColor,
  });

  final String audioAsset;
  final String title;
  final Color  accentColor;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  bool _saving = false;

  Future<void> _onTap() async {
    if (_saving) return;
    setState(() => _saving = true);
    await SaveService.saveSong(
      context    : context,
      audioAsset : widget.audioAsset,
      title      : widget.title,
      accentColor: widget.accentColor,
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _onTap,
    child: Row(children: [
      _saving
          ? SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: widget.accentColor))
          : Icon(Icons.download_outlined, color: widget.accentColor, size: 18),
      const SizedBox(width: 10),
      Text(_saving ? 'Saving...' : 'Save',
          style: GoogleFonts.lexend(
              color     : const Color(0xFF2C2C3E),
              fontSize  : 13,
              fontWeight: FontWeight.w500)),
    ]),
  );
}