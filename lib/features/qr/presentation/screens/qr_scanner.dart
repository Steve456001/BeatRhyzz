import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

// QR Scanner page — premium light theme.
// On scan: shows a styled bottom sheet with profile info.
// "Add to Contacts" does 3 things:
//   1. Sends follow/friend request inside Beatrhyzz (Firestore).
//   2. Saves to phone contacts via url_launcher (tel: scheme trick).
//   3. Navigates to the scanned user's profile page.
//
// Dependencies needed:
//   url_launcher: ^6.2.0
//   flutter_contacts: ^1.1.9+2  (for phone contact save)
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({
    // Optional: pass current user's uid for follow logic.
    this.currentUserId,
    // Optional callback to navigate to a profile.
    // Called with scanned displayName so caller can look up user.
    this.onNavigateToProfile,
    super.key,
  });

  final String? currentUserId;
  final void Function(String displayName)? onNavigateToProfile;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );

  bool _isProcessingScan = false;

  void _showPluginError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showScanResult(String rawValue) async {
    Map<String, dynamic>? parsedData;
    try {
      final decoded = jsonDecode(rawValue);
      if (decoded is Map<String, dynamic>) parsedData = decoded;
    } catch (_) {}

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _ScanResultSheet(
        parsedData: parsedData,
        rawValue: rawValue,
        currentUserId: widget.currentUserId,
        onNavigateToProfile: (name) {
          Navigator.of(ctx).pop();
          // Small delay so sheet closes before navigation.
          Future.delayed(const Duration(milliseconds: 200), () {
            widget.onNavigateToProfile?.call(name);
          });
        },
      ),
    );
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessingScan) return;
    final rawValue = capture.barcodes.isNotEmpty
        ? capture.barcodes.first.rawValue
        : null;
    if (rawValue == null || rawValue.trim().isEmpty) return;

    _isProcessingScan = true;
    try {
      await _controller.stop();
      await _showScanResult(rawValue);
    } on MissingPluginException {
      _showPluginError(
        'Scanner plugin not loaded. Please fully restart the app.',
      );
    } on PlatformException catch (e) {
      _showPluginError('Scanner error: ${e.message ?? e.code}');
    } finally {
      if (mounted) {
        try {
          await _controller.start();
        } on MissingPluginException {
          // Already informed above.
        } on PlatformException {
          // Ignore restart failures.
        }
      }
      _isProcessingScan = false;
    }
  }

  Future<void> _pickFromGalleryAndScan() async {
    if (_isProcessingScan) return;
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return;

    _isProcessingScan = true;
    try {
      await _controller.stop();
      final capture = await _controller.analyzeImage(image.path);
      final rawValue =
          (capture != null && capture.barcodes.isNotEmpty)
              ? capture.barcodes.first.rawValue
              : null;

      if (rawValue == null || rawValue.trim().isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No QR code found in selected image.')),
        );
        return;
      }
      await _showScanResult(rawValue);
    } on MissingPluginException {
      _showPluginError(
        'Scanner plugin not loaded. Please fully restart the app.',
      );
    } on PlatformException catch (e) {
      _showPluginError('Scanner error: ${e.message ?? e.code}');
    } finally {
      if (mounted) {
        try {
          await _controller.start();
        } on MissingPluginException {
          //
        } on PlatformException {
          //
        }
      }
      _isProcessingScan = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8E0D5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8E0D5),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF806040),
          ),
        ),
        title: const Text(
          'Scan Profile',
          style: TextStyle(
            color: Color(0xFF1A1008),
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _pickFromGalleryAndScan,
            icon: const Icon(
              Icons.photo_library_outlined,
              color: Color(0xFF806040),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview with warm border.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: _onDetect,
                    ),
                    // Scan frame overlay.
                    const _ScanFrameOverlay(),
                  ],
                ),
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Text(
              'Point camera at a Beatrhyzz profile QR',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF907050),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scan frame overlay ──
// Four corner brackets drawn over camera feed.
class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final frameSize = size.width * 0.62;
        final left = (size.width - frameSize) / 2;
        final top = (size.height - frameSize) / 2;

        return CustomPaint(
          size: size,
          painter: _FramePainter(
            frameRect: Rect.fromLTWH(left, top, frameSize, frameSize),
          ),
        );
      },
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.frameRect});
  final Rect frameRect;

  @override
  void paint(Canvas canvas, Size size) {
    // Dim overlay.
    final dimPaint = Paint()..color = Colors.black.withAlpha(120);
    final framePath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(
        RRect.fromRectAndRadius(frameRect, const Radius.circular(12)),
      );
    canvas.drawPath(
      framePath..fillType = PathFillType.evenOdd,
      dimPaint,
    );

    // Corner brackets.
    final bracketPaint = Paint()
      ..color = const Color(0xFFE07040)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const bLen = 24.0;
    final l = frameRect.left;
    final t = frameRect.top;
    final r = frameRect.right;
    final b = frameRect.bottom;

    // TL
    canvas.drawPath(
      Path()
        ..moveTo(l, t + bLen)
        ..lineTo(l, t)
        ..lineTo(l + bLen, t),
      bracketPaint,
    );
    // TR
    canvas.drawPath(
      Path()
        ..moveTo(r - bLen, t)
        ..lineTo(r, t)
        ..lineTo(r, t + bLen),
      bracketPaint,
    );
    // BL
    canvas.drawPath(
      Path()
        ..moveTo(l, b - bLen)
        ..lineTo(l, b)
        ..lineTo(l + bLen, b),
      bracketPaint,
    );
    // BR
    canvas.drawPath(
      Path()
        ..moveTo(r - bLen, b)
        ..lineTo(r, b)
        ..lineTo(r, b - bLen),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frameRect != frameRect;
}

// ── Scan Result Bottom Sheet ──
class _ScanResultSheet extends StatefulWidget {
  const _ScanResultSheet({
    required this.parsedData,
    required this.rawValue,
    required this.currentUserId,
    required this.onNavigateToProfile,
  });

  final Map<String, dynamic>? parsedData;
  final String rawValue;
  final String? currentUserId;
  final void Function(String displayName) onNavigateToProfile;

  @override
  State<_ScanResultSheet> createState() => _ScanResultSheetState();
}

class _ScanResultSheetState extends State<_ScanResultSheet> {
  // Track action states.
  bool _isFollowLoading = false;
  bool _isContactSaveLoading = false;
  bool _followDone = false;
  bool _contactSaveDone = false;

  String get _displayName =>
      (widget.parsedData?['display_name'] ?? '').toString();
  String get _bio => (widget.parsedData?['bio'] ?? '').toString();
  String get _vibeIdentity =>
      (widget.parsedData?['vibe_identity'] ?? '').toString();
  String get _handle => '@${_displayName.toLowerCase().replaceAll(' ', '')}';
  String get _initial =>
      _displayName.trim().isNotEmpty
          ? _displayName.trim()[0].toUpperCase()
          : '?';

  // ── 1. Follow on Beatrhyzz (Firestore) ──
  // TODO: Replace with your actual Firestore follow logic.
  // Example: write to users/{scannedUserId}/followers/{currentUserId}
  Future<void> _sendFollowRequest() async {
    if (_isFollowLoading || _followDone) return;
    setState(() => _isFollowLoading = true);
    try {
      // Simulated delay — replace with actual Firestore call.
      // await FirebaseFirestore.instance
      //   .collection('users')
      //   .doc(scannedUserId)
      //   .collection('followers')
      //   .doc(widget.currentUserId)
      //   .set({'followedAt': FieldValue.serverTimestamp()});
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _followDone = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Follow failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
  }

  // ── 2. Save to phone contacts ──
  // Uses url_launcher to open native contacts app with pre-filled name.
  // For full contact save (with notes/bio), add flutter_contacts package.
  Future<void> _saveToPhoneContacts() async {
    if (_isContactSaveLoading || _contactSaveDone) return;
    setState(() => _isContactSaveLoading = true);
    try {
      // Simple approach: launch contacts app via tel scheme.
      // For richer save, use flutter_contacts package instead.
      //
      // flutter_contacts approach (add to pubspec):
      // final contact = Contact()
      //   ..name.first = _displayName
      //   ..notes = [Note(_bio)]
      //   ..socialMedias = [SocialMedia(_handle, label: SocialMediaLabel.other)];
      // await FlutterContacts.openExternalEdit(contact);

      // Fallback: open native new-contact intent with name pre-filled.
      final encoded = Uri.encodeComponent(_displayName);
      final uri = Uri.parse('intent://contacts/add?name=$encoded#Intent;end');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        // iOS fallback — open Contacts app.
        await launchUrl(Uri.parse('contacts://'));
      }
      if (mounted) setState(() => _contactSaveDone = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open contacts app.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isContactSaveLoading = false);
    }
  }

  // ── 3. Navigate to profile ──
  void _goToProfile() {
    widget.onNavigateToProfile(_displayName);
  }

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFFBF6);
    const tealGradStart = Color(0xFFE8F8F0);
    const tealGradMid = Color(0xFFA8EDD8);
    const peachGradEnd = Color(0xFFFFE0C8);
    const accentGreen = Color(0xFF30B880);
    const accentOrange = Color(0xFFE07040);

    final isProfileQr = widget.parsedData != null;

    return Container(
      decoration: const BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Hero gradient ──
          SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tealGradStart, tealGradMid, peachGradEnd],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                // Blob.
                Positioned(
                  top: -40,
                  right: -20,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(76),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(50),
                        topRight: Radius.circular(50),
                        bottomLeft: Radius.circular(60),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                  ),
                ),
                // Success ring.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accentGreen.withAlpha(51),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF50D0A0), Color(0xFF28A870)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Profile Scanned!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A3028),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Wave divider.
          CustomPaint(
            size: const Size(double.infinity, 18),
            painter: _WavePainter2(tealGradMid),
          ),

          // ── Sheet body ──
          Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              2,
              22,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: isProfileQr
                ? _ProfileBody(
                    displayName: _displayName,
                    handle: _handle,
                    initial: _initial,
                    bio: _bio,
                    vibeIdentity: _vibeIdentity,
                    accentOrange: accentOrange,
                    accentGreen: accentGreen,
                    isFollowLoading: _isFollowLoading,
                    isContactSaveLoading: _isContactSaveLoading,
                    followDone: _followDone,
                    contactSaveDone: _contactSaveDone,
                    onFollow: _sendFollowRequest,
                    onSaveContact: _saveToPhoneContacts,
                    onViewProfile: _goToProfile,
                    onScanAgain: () => Navigator.of(context).pop(),
                  )
                : _RawBody(
                    rawValue: widget.rawValue,
                    onScanAgain: () => Navigator.of(context).pop(),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Profile result body ──
class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.displayName,
    required this.handle,
    required this.initial,
    required this.bio,
    required this.vibeIdentity,
    required this.accentOrange,
    required this.accentGreen,
    required this.isFollowLoading,
    required this.isContactSaveLoading,
    required this.followDone,
    required this.contactSaveDone,
    required this.onFollow,
    required this.onSaveContact,
    required this.onViewProfile,
    required this.onScanAgain,
  });

  final String displayName;
  final String handle;
  final String initial;
  final String bio;
  final String vibeIdentity;
  final Color accentOrange;
  final Color accentGreen;
  final bool isFollowLoading;
  final bool isContactSaveLoading;
  final bool followDone;
  final bool contactSaveDone;
  final VoidCallback onFollow;
  final VoidCallback onSaveContact;
  final VoidCallback onViewProfile;
  final VoidCallback onScanAgain;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Profile preview card.
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0E8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEDE5D8)),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Avatar.
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFD0B0), Color(0xFFF09060)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1008),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      handle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB08060),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Vibe chip.
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA0DDC0)),
                ),
                padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: Color(0xFF30B880),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      vibeIdentity.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A6040),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Info rows.
        _InfoRow(
          iconBg: const Color(0xFFFFF0E4),
          icon: Icons.short_text_rounded,
          iconColor: const Color(0xFFE07040),
          label: 'Bio',
          value: bio.trim().isEmpty ? '—' : bio,
        ),
        const SizedBox(height: 10),
        _InfoRow(
          iconBg: const Color(0xFFE8F0FF),
          icon: Icons.music_note_rounded,
          iconColor: const Color(0xFF5060D0),
          label: 'Vibe Identity',
          value: vibeIdentity.trim().isEmpty ? '—' : vibeIdentity,
        ),
        const SizedBox(height: 20),

        // ── Action buttons ──

        // Follow on Beatrhyzz.
        _ActionButton(
          label: followDone ? 'Following on Beatrhyzz ✓' : 'Follow on Beatrhyzz',
          isLoading: isFollowLoading,
          isDone: followDone,
          primaryColor: accentOrange,
          onTap: onFollow,
          icon: Icons.person_add_alt_1_rounded,
        ),
        const SizedBox(height: 8),

        // Save to phone contacts.
        _ActionButton(
          label: contactSaveDone ? 'Saved to Contacts ✓' : 'Save to Phone Contacts',
          isLoading: isContactSaveLoading,
          isDone: contactSaveDone,
          primaryColor: const Color(0xFF5060D0),
          onTap: onSaveContact,
          icon: Icons.contact_page_outlined,
        ),
        const SizedBox(height: 8),

        // View profile.
        _ActionButton(
          label: 'View Profile',
          isLoading: false,
          isDone: false,
          primaryColor: accentGreen,
          onTap: onViewProfile,
          icon: Icons.open_in_new_rounded,
        ),
        const SizedBox(height: 8),

        // Scan again — outlined.
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onScanAgain,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE0D8CC)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'Scan Again',
              style: TextStyle(
                color: Color(0xFF806040),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Info row with icon ──
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.iconBg,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final Color iconBg;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB08860),
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF2A1808),
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Unified action button ──
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.isLoading,
    required this.isDone,
    required this.primaryColor,
    required this.onTap,
    required this.icon,
  });

  final String label;
  final bool isLoading;
  final bool isDone;
  final Color primaryColor;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: (isLoading || isDone) ? null : onTap,
        icon: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white.withAlpha(200),
                ),
              )
            : Icon(icon, size: 16),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDone
              ? const Color(0xFF50D0A0)
              : primaryColor,
          disabledBackgroundColor: isDone
              ? const Color(0xFF50D0A0)
              : primaryColor.withAlpha(100),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withAlpha(200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
    );
  }
}

// ── Raw text result body (non-JSON QR) ──
class _RawBody extends StatelessWidget {
  const _RawBody({required this.rawValue, required this.onScanAgain});
  final String rawValue;
  final VoidCallback onScanAgain;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'QR CONTENT',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFFB08860),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0E8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEDE5D8)),
          ),
          child: Text(
            rawValue,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF2A1808),
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onScanAgain,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE07040),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
            ),
            child: const Text(
              'Scan Again',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Wave painter for sheet divider.
class _WavePainter2 extends CustomPainter {
  _WavePainter2(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        size.width * 0.17,
        size.height,
        size.width * 0.43,
        0,
        size.width * 0.55,
        size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.67,
        size.height,
        size.width * 0.85,
        0,
        size.width,
        size.height * 0.42,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter2 old) => old.color != color;
}