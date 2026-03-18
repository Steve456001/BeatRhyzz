import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

// This page scans QR codes.
// It expects JSON with display_name, bio, vibe_identity.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  // Scanner controller.
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );

  // Prevent multiple popups for same scan.
  bool _isProcessingScan = false;

  // Show scanner plugin error in UI.
  void _showPluginError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Show parsed result popup from one scanned value.
  Future<void> _showScanResult(String rawValue) async {
    // Try decode as JSON payload.
    Map<String, dynamic>? parsedData;
    try {
      final decoded = jsonDecode(rawValue);
      if (decoded is Map<String, dynamic>) {
        parsedData = decoded;
      }
    } catch (_) {
      // Keep parsedData null when QR is plain text.
    }

    if (!mounted) {
      return;
    }

    // Show scan result in bottom sheet.
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11141D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        final displayName = (parsedData?['display_name'] ?? '').toString();
        final bio = (parsedData?['bio'] ?? '').toString();
        final vibeIdentity = (parsedData?['vibe_identity'] ?? '').toString();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Scanned Data',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),

              // If JSON matches profile payload, show clean fields.
              if (parsedData != null) ...[
                _ScanInfoRow(label: 'Display Name', value: displayName),
                _ScanInfoRow(label: 'Bio', value: bio),
                _ScanInfoRow(label: 'Vibe Identity', value: vibeIdentity),
              ] else ...[
                // For non-JSON QR, show raw text.
                const Text(
                  'Raw Value',
                  style: TextStyle(
                    color: Color(0xFF9DA3AE),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  rawValue,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ],

              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8FA2FF),
                  ),
                  child: const Text(
                    'Scan Again',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Called when scanner detects code from camera.
  Future<void> _onDetect(BarcodeCapture capture) async {
    // Ignore if already handling one result.
    if (_isProcessingScan) {
      return;
    }

    final barcode = capture.barcodes.isNotEmpty ? capture.barcodes.first : null;
    final rawValue = barcode?.rawValue;

    // Ignore empty scans.
    if (rawValue == null || rawValue.trim().isEmpty) {
      return;
    }

    _isProcessingScan = true;
    try {
      // Stop camera while showing result.
      await _controller.stop();
      await _showScanResult(rawValue);
    } on MissingPluginException {
      _showPluginError(
        'Scanner plugin not loaded. Please stop app and run again (full restart).',
      );
    } on PlatformException catch (error) {
      _showPluginError('Scanner error: ${error.message ?? error.code}');
    } finally {
      // Restart scanner after popup closes.
      if (mounted) {
        try {
          await _controller.start();
        } on MissingPluginException {
          // Ignore here; user already informed above.
        } on PlatformException {
          // Ignore restart failures to avoid crash loop.
        }
      }
      _isProcessingScan = false;
    }
  }

  // Pick an image from gallery and scan QR from that image.
  Future<void> _pickFromGalleryAndScan() async {
    if (_isProcessingScan) {
      return;
    }

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) {
      return;
    }

    _isProcessingScan = true;
    try {
      // Pause camera while scanning selected image.
      await _controller.stop();

      // Analyze image and detect QR.
      final capture = await _controller.analyzeImage(image.path);

      final barcode = capture != null && capture.barcodes.isNotEmpty
          ? capture.barcodes.first
          : null;
      final rawValue = barcode?.rawValue;

      if (rawValue == null || rawValue.trim().isEmpty) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No QR code found in selected image.')),
        );
        return;
      }

      await _showScanResult(rawValue);
    } on MissingPluginException {
      _showPluginError(
        'Scanner plugin not loaded. Please stop app and run again (full restart).',
      );
    } on PlatformException catch (error) {
      _showPluginError('Scanner error: ${error.message ?? error.code}');
    } finally {
      // Resume camera after gallery scan flow.
      if (mounted) {
        try {
          await _controller.start();
        } on MissingPluginException {
          // Ignore restart failures to avoid crash.
        } on PlatformException {
          // Ignore restart failures to avoid crash.
        }
      }
      _isProcessingScan = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0E14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0E14),
        title: const Text('QR Scanner'),
        actions: [
          // Pick QR image from gallery.
          IconButton(
            onPressed: _pickFromGalleryAndScan,
            icon: const Icon(Icons.photo_library_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera preview area.
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                ),
              ),
            ),
          ),

          // Simple help text.
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              'Place QR code inside camera view to scan profile data.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF9DA3AE), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// Reusable row to show scanned key/value pairs.
class _ScanInfoRow extends StatelessWidget {
  const _ScanInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF9DA3AE),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.trim().isEmpty ? '--' : value,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
