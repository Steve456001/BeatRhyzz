import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

// This page shows profile QR code.
// QR contains display name, bio, and vibe identity.
class QrGeneratorPage extends StatelessWidget {
  const QrGeneratorPage({
    required this.displayName,
    required this.bio,
    required this.vibeIdentity,
    this.profileImageUrl,
    super.key,
  });

  // Data coming from Profile page.
  final String displayName;
  final String bio;
  final String vibeIdentity;
  final String? profileImageUrl;

  // Build one clean payload for QR.
  // Scanner can read this JSON text.
  String _buildQrPayload() {
    final payload = {
      'display_name': displayName,
      'bio': bio,
      'vibe_identity': vibeIdentity,
    };
    return jsonEncode(payload);
  }

  @override
  Widget build(BuildContext context) {
    // Screen colors.
    const bgColor = Color(0xFF0B1730);
    const cardColor = Colors.white;
    const qrColor = Color(0xFF4C7EE5);

    // Final QR text data.
    final qrData = _buildQrPayload();

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with back button.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ],
              ),
            ),

            // Center card area.
            Expanded(
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // White rounded card.
                    Container(
                      width: 340,
                      margin: const EdgeInsets.only(top: 58),
                      padding: const EdgeInsets.fromLTRB(18, 74, 18, 18),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // QR code block.
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              QrImageView(
                                data: qrData,
                                version: QrVersions.auto,
                                size: 280,
                                gapless: true,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: qrColor,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: qrColor,
                                ),
                                backgroundColor: Colors.white,
                              ),

                              // Center icon circle like sample design.
                              Container(
                                width: 58,
                                height: 58,
                                decoration: const BoxDecoration(
                                  color: qrColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  size: 28,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Top avatar circle.
                    CircleAvatar(
                      radius: 58,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 54,
                        backgroundColor: const Color(0xFFE6E6E6),
                        backgroundImage:
                            profileImageUrl != null &&
                                profileImageUrl!.trim().isNotEmpty
                            ? NetworkImage(profileImageUrl!)
                            : null,
                        child:
                            profileImageUrl == null ||
                                profileImageUrl!.trim().isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 52,
                                color: Color(0xFF8A8A8A),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
