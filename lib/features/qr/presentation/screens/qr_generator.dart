import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({
    required this.displayName,
    required this.bio,
    required this.vibeIdentity,
    this.profileImageUrl,
    super.key,
  });

  final String displayName;
  final String bio;
  final String vibeIdentity;
  final String? profileImageUrl;

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _eqController;
  static const List<double> _eqHeights = [8, 16, 10, 18, 7, 13];

  @override
  void initState() {
    super.initState();
    _eqController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _eqController.dispose();
    super.dispose();
  }

  String _buildQrPayload() {
    return jsonEncode({
      'display_name': widget.displayName,
      'bio': widget.bio,
      'vibe_identity': widget.vibeIdentity,
      if (widget.profileImageUrl != null &&
          widget.profileImageUrl!.trim().isNotEmpty)
        'profile_image_url': widget.profileImageUrl,
    });
  }

  String get _initial =>
      widget.displayName.trim().isNotEmpty
          ? widget.displayName.trim()[0].toUpperCase()
          : '?';

  String get _handle =>
      '@${widget.displayName.toLowerCase().replaceAll(' ', '')}';

  @override
  Widget build(BuildContext context) {
    // Warm terracotta palette — matched exactly to QR dot color.
    const bgPage    = Color(0xFFEDE5DC);
    const cream     = Color(0xFFFAF6F0);
    const cardBorder = Color(0xFFE2D5C8);
    const accentOrange = Color(0xFFCB6843); // terracotta
    const qrColor      = Color(0xFFCB6843);

    final qrData = _buildQrPayload();

    return Scaffold(
      backgroundColor: bgPage,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: const Color(0xFF8A6040),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 8,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: cream,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: cardBorder),
                    ),
                    // clipBehavior ensures gradient fills full card width.
                    clipBehavior: Clip.hardEdge,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Top gradient — full card width ──
                        _TopSection(
                          accentOrange: accentOrange,
                          initial: _initial,
                          profileImageUrl: widget.profileImageUrl,
                        ),

                        // ── Body ──
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment:
                                    CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '|| ${widget.displayName} ||',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1C1008),
                                        letterSpacing: -0.3,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _handle,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFAA8060),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              _VibeChip(
                                label: widget.vibeIdentity,
                                accentOrange: accentOrange,
                              ),
                              const SizedBox(height: 16),

                              // QR box.
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDF8F4),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFECE0D4),
                                  ),
                                ),
                                padding: const EdgeInsets.all(14),
                                child: Center(
                                  child: QrImageView(
                                    data: qrData,
                                    version: QrVersions.auto,
                                    size: 220,
                                    gapless: false,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: qrColor,
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape:
                                          QrDataModuleShape.square,
                                      color: qrColor,
                                    ),
                                    backgroundColor: Color(0xFFFDF8F4),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Bottom strip.
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment:
                                    CrossAxisAlignment.center,
                                children: [
                                  _AnimatedEqBars(
                                    controller: _eqController,
                                    heights: _eqHeights,
                                    color: accentOrange,
                                  ),
                                  const Text(
                                    'scan to connect',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFFAA9070),
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Text(
                                    'BRHYZZ',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: accentOrange,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Top section ──
// FIX: Uses LayoutBuilder so gradient always stretches to full card width.
// Avatar peek is achieved by extra bottom space in the SizedBox.
class _TopSection extends StatelessWidget {
  const _TopSection({
    required this.accentOrange,
    required this.initial,
    required this.profileImageUrl,
  });

  final Color accentOrange;
  final String initial;
  final String? profileImageUrl;

  @override
  Widget build(BuildContext context) {
    const double bandH   = 120.0; // gradient band height
    const double avatarD = 96.0;  // avatar diameter
    const double peek    = 26.0;  // how much avatar peeks below band

    return SizedBox(
      // Total height = band + peek so avatar isn't clipped.
      height: bandH + peek,
      child: Stack(
        clipBehavior: Clip.none,
        children: [

          // ── Full-width gradient band ──
          // Positioned to exact card width via left:0/right:0.
          Positioned(
            top: 0, left: 0, right: 0,
            child: SizedBox(
              height: bandH,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFE8CEBA), // warm peach top
                      const Color(0xFFD9B49A), // terracotta mid
                      const Color(0xFFF2E8E0), // near-cream fade bottom
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Subtle center vertical accent stripe (matches screenshot style).
          Positioned(
            top: 0, bottom: peek, left: 0, right: 0,
            child: Align(
              alignment: Alignment.center,
              child: Container(
                width: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      accentOrange.withAlpha(45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Blob — top left.
          Positioned(
            top: -25, left: -18,
            child: Container(
              width: 110, height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(45),
                borderRadius: const BorderRadius.only(
                  topLeft:     Radius.circular(44),
                  topRight:    Radius.circular(28),
                  bottomLeft:  Radius.circular(32),
                  bottomRight: Radius.circular(55),
                ),
              ),
            ),
          ),

          // Blob — top right.
          Positioned(
            top: -15, right: -12,
            child: Container(
              width: 85, height: 85,
              decoration: BoxDecoration(
                color: accentOrange.withAlpha(25),
                borderRadius: const BorderRadius.only(
                  topLeft:     Radius.circular(38),
                  topRight:    Radius.circular(28),
                  bottomLeft:  Radius.circular(50),
                  bottomRight: Radius.circular(20),
                ),
              ),
            ),
          ),

          // ── Avatar ──
          // Bottom: 0 → bottom edge of the SizedBox, so avatar peeks below band.
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Center(
              child: Container(
                width: avatarD + 8,
                height: avatarD + 8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accentOrange.withAlpha(40),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: CircleAvatar(
                    radius: avatarD / 2,
                    backgroundColor: const Color(0xFFDDA080),
                    backgroundImage:
                        profileImageUrl != null &&
                            profileImageUrl!.trim().isNotEmpty
                        ? NetworkImage(profileImageUrl!)
                        : null,
                    child:
                        profileImageUrl == null ||
                            profileImageUrl!.trim().isEmpty
                        ? Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -1,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Vibe chip ──
class _VibeChip extends StatelessWidget {
  const _VibeChip({required this.label, required this.accentOrange});
  final String label;
  final Color accentOrange;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: accentOrange.withAlpha(18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentOrange.withAlpha(70)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: accentOrange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accentOrange,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated EQ bars ──
class _AnimatedEqBars extends StatelessWidget {
  const _AnimatedEqBars({
    required this.controller,
    required this.heights,
    required this.color,
  });

  final AnimationController controller;
  final List<double> heights;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(heights.length, (i) {
            final phase = (i * 0.15) % 1.0;
            final raw = (controller.value + phase) % 1.0;
            final t = raw < 0.5 ? raw * 2 : 2 - raw * 2;
            final h = 4 + (heights[i] - 4) * t;
            return Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Container(
                width: 3,
                height: h,
                decoration: BoxDecoration(
                  color: color.withAlpha(160 + (80 * t).toInt()),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}