import 'dart:io';

import 'package:beatrhyz/features/auth/presentation/screens/share.dart';
import 'package:beatrhyz/features/profile/presentation/screens/edit_profile_page.dart';
import 'package:beatrhyz/features/profile/presentation/screens/user_profile_search_screen.dart';
import 'package:beatrhyz/features/qr/presentation/screens/qr_generator.dart';
import 'package:beatrhyz/features/qr/presentation/screens/qr_scanner.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beatrhyz/services/supabase/supabase_avatar_service.dart';

class ProfliePage extends StatefulWidget {
  const ProfliePage({super.key});

  @override
  State<ProfliePage> createState() => _ProfliePageState();
}

class _ProfliePageState extends State<ProfliePage> {
  // ── Palette ──
  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark = Color(0xFF2C2C3E);
  static const Color _muted = Color(0xFF9898A8);
  static const Color _accent = Color(0xFF6060A0);

  String get _avatarUrlKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'profile_avatar_url_$uid';
  }

  final _supabaseAvatarService = SupabaseAvatarService();
  final _userInfoService = SupabaseUserInfoService();

  String _displayName = '|| USER ||';
  String _bio =
      'Music chat addict ✨I collect late-night tracks and turn them into stories.';
  String _vibeIdentity = 'Calm + Deep';
  String _beatRhyzId = 'BRX-RN-27';
  String _peakVibeHour = '10';
  String _instagramId = '';
  String _facebookId = '';
  String _telegramId = '';
  String _mobileNumber = '';
  String? _profileUrl;

  File? _avatarFile;
  String? _avatarUrl;
  bool _isAvatarUploading = false;
  int _avatarRefreshToken = 0;

  final List<Map<String, String>> _favMusic = const [
    {
      'title': 'Neelothi (From "Sirai")',
      'artist': 'Sooraj Santhosh, Chinmayi, Justin',
    },
    {'title': 'Adada Mazhaida', 'artist': 'Yuvan Shankar Raja, Rahul Nambiar'},
    {'title': 'Pottala Muttaye', 'artist': 'Santhosh Narayanan, Sublahshini'},
  ];

  bool get _hasSocialIds =>
      _instagramId.trim().isNotEmpty ||
      _facebookId.trim().isNotEmpty ||
      _telegramId.trim().isNotEmpty ||
      (_mobileNumber.trim().isNotEmpty && _mobileNumber.trim() != '0');

  void _setAvatarLoading(bool v) {
    if (!mounted) return;
    setState(() => _isAvatarUploading = v);
  }

  Widget _buildAvatarContent() {
    if (_isAvatarUploading) {
      return const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        ),
      );
    }
    if (_avatarFile != null) {
      return ClipOval(child: Image.file(_avatarFile!, fit: BoxFit.cover));
    }
    if (_avatarUrl != null) {
      return ClipOval(
        child: Image.network(
          _avatarUrl!,
          fit: BoxFit.cover,
          loadingBuilder: (_, child, p) => p == null
              ? child
              : const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, size: 34, color: _muted),
        ),
      );
    }
    return Icon(Icons.person, size: 34, color: _muted);
  }

  @override
  void initState() {
    super.initState();
    _loadSavedAvatar();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final row = await _userInfoService.ensureCurrentUserRowExists(
        displayName: _displayName,
        bio: _bio,
        vibeIdentity: _vibeIdentity,
      );
      if (!mounted) return;
      setState(() {
        _displayName = (row['display_name'] ?? _displayName).toString();
        _bio = (row['bio'] ?? _bio).toString();
        _vibeIdentity = (row['vibe_identity'] ?? _vibeIdentity).toString();
        _beatRhyzId = _userInfoService.normalizeBeatRhyzId(
          (row['beat_rhyz_id'] ?? _beatRhyzId).toString(),
        );
        _peakVibeHour = (row['peak_vibe_hour'] ?? _peakVibeHour).toString();
        _instagramId = (row['instagram_id'] ?? '').toString();
        _facebookId = (row['facebook_id'] ?? '').toString();
        _telegramId = (row['telegram_id'] ?? '').toString();
        _mobileNumber = (row['moblie_number'] ?? '').toString();
        _profileUrl = row['profile_url']?.toString();
      });
    } catch (_) {}
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const EditProfliePage()));
    if (updated == true) {
      await _loadSavedAvatar();
      await _loadUserInfo();
    }
  }

  Future<void> _openQrPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrGeneratorPage(
          displayName: _displayName,
          bio: _bio,
          vibeIdentity: _vibeIdentity,
          profileImageUrl: _avatarUrl ?? _profileUrl,
        ),
      ),
    );
  }

  Future<void> _openQrScannerPage() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrScannerPage(
          currentUserId: currentUser.uid,
          onNavigateToProfile: (name) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => UserProfileSearchScreen(displayName: name),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _loadSavedAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final savedAvatarUrl = prefs.getString(_avatarUrlKey);
    if (!mounted) return;
    setState(() => _avatarUrl = savedAvatarUrl);
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    final file = File(image.path);
    setState(() {
      _avatarFile = file;
      _avatarRefreshToken++;
    });
    _setAvatarLoading(true);
    try {
      final uploadedUrl = await _supabaseAvatarService.uploadAvatar(
        file: _avatarFile!,
        bucket: 'images',
        folder: 'uploads',
        oldAvatarUrl: _avatarUrl,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarUrlKey, uploadedUrl);
      await _userInfoService.updateCurrentUserInfo(profileUrl: uploadedUrl);
      if (!mounted) return;
      setState(() {
        _avatarFile = null;
        _avatarUrl = uploadedUrl;
        _avatarRefreshToken++;
      });
    } catch (_) {
    } finally {
      _setAvatarLoading(false);
    }
  }

  // ── Neumorphic helpers ──
  Widget _neuCard({required Widget child, EdgeInsets? padding}) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.white.withOpacity(0.90),
          blurRadius: 12,
          offset: const Offset(-4, -4),
        ),
        BoxShadow(
          color: const Color(0xFFA8A8B8).withOpacity(0.45),
          blurRadius: 12,
          offset: const Offset(4, 4),
        ),
      ],
    ),
    child: child,
  );

  Widget _neuBtn({
    required Widget child,
    required VoidCallback onTap,
    bool filled = false,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 48,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFA8A8B8).withOpacity(0.45),
            blurRadius: 8,
            offset: const Offset(3, 3),
          ),
        ],
      ),
      child: Center(child: child),
    ),
  );

  Widget _neuIconBtn({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(0.90),
                blurRadius: 8,
                offset: const Offset(-3, -3),
              ),
              BoxShadow(
                color: const Color(0xFFA8A8B8).withOpacity(0.45),
                blurRadius: 8,
                offset: const Offset(3, 3),
              ),
            ],
          ),
          child: Icon(icon, color: _dark, size: 18),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,

      // ── AppBar ──
      appBar: null,

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── AppBar ──
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                child: Row(
                  children: [
                    _neuIconBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Profile',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.lexend(
                          color: _dark,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    _neuIconBtn(
                      icon: Icons.edit_outlined,
                      onTap: _openEditProfile,
                    ),
                    const SizedBox(width: 8),
                    _neuIconBtn(
                      icon: Icons.qr_code_scanner_outlined,
                      onTap: _openQrScannerPage,
                    ),
                  ],
                ),
              ),
            ),

            // ── Profile header card ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromARGB(
                      255,
                      154,
                      153,
                      153,
                    ).withOpacity(0.40),
                    blurRadius: 24,
                    offset: const Offset(5, 5),
                  ),
                  BoxShadow(
                    color: const Color.fromARGB(
                      255,
                      235,
                      235,
                      240,
                    ).withOpacity(0.40),
                    blurRadius: 24,
                    offset: const Offset(-5, -5),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar
                  GestureDetector(
                    onTap: _pickAndUploadAvatar,
                    child: Stack(
                      children: [
                        Container(
                          key: ValueKey('avatar_$_avatarRefreshToken'),
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _surface,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.90),
                                blurRadius: 8,
                                offset: const Offset(-3, -3),
                              ),
                              BoxShadow(
                                color: const Color(
                                  0xFFA8A8B8,
                                ).withOpacity(0.45),
                                blurRadius: 8,
                                offset: const Offset(3, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(child: _buildAvatarContent()),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: _accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: _accent.withOpacity(0.35),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add,
                              size: 11,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _displayName,
                          style: GoogleFonts.lexend(
                            color: _dark,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _bio,
                          style: GoogleFonts.lexend(
                            color: _muted,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Action buttons ──
            Row(
              children: [
                Expanded(
                  child: _neuBtn(
                    filled: true,
                    onTap: () {},
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.person_add_alt_1,
                          size: 16,
                          color: _accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Invite Friends',
                          style: GoogleFonts.lexend(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _neuBtn(
                    onTap: () => shareProfile(
                      context: context,
                      displayName: _displayName,
                      vibeIdentity: _vibeIdentity,
                      beatRhyzId: _beatRhyzId,
                      profileUrl: _profileUrl,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.share_outlined, color: _accent, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Share',
                          style: GoogleFonts.lexend(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _neuBtn(
                  onTap: _openQrPage,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Icon(Icons.qr_code_2, color: _accent, size: 22),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // ── Favourite Music ──
            Text(
              'Favorite Music',
              style: GoogleFonts.lexend(
                color: _dark,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ..._favMusic.map(
              (song) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _neuCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.music_note_rounded,
                          color: _accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song['title']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song['artist']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.lexend(
                                color: _muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.more_vert, color: _muted, size: 20),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Vibe Identity ──
            Text(
              'VIBE IDENTITY',
              style: GoogleFonts.lexend(
                color: _accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
              ),
            ),
            const SizedBox(height: 10),
            _neuCard(
              child: Column(
                children: [
                  _infoRow(
                    'BeatRhyz ID',
                    _beatRhyzId.trim().isEmpty ? '--' : _beatRhyzId,
                  ),
                  _divider(),
                  _infoRow(
                    'Vibe Identity',
                    _vibeIdentity.trim().isEmpty ? '--' : _vibeIdentity,
                  ),
                  _divider(),
                  _infoRow(
                    'Peak Vibe Hour',
                    _peakVibeHour.trim().isEmpty ? '--' : _peakVibeHour,
                  ),
                ],
              ),
            ),

            if (_hasSocialIds) ...[
              const SizedBox(height: 18),
              Text(
                'SOCIAL IDS',
                style: GoogleFonts.lexend(
                  color: _accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 10),
              _neuCard(
                child: Column(
                  children: [
                    if (_instagramId.trim().isNotEmpty) ...[
                      _infoRow('Instagram ID', _instagramId),
                      _divider(),
                    ],
                    if (_facebookId.trim().isNotEmpty) ...[
                      _infoRow('Facebook ID', _facebookId),
                      _divider(),
                    ],
                    if (_telegramId.trim().isNotEmpty) ...[
                      _infoRow('Telegram ID', _telegramId),
                      _divider(),
                    ],
                    if (_mobileNumber.trim().isNotEmpty &&
                        _mobileNumber.trim() != '0')
                      _infoRow('Mobile Number', _mobileNumber),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),

            // ── Privacy note ──
            _neuCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded, color: _accent, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '🎵 BeatRhyz — Where Music Meets Your Vibe.\n🔒 Your profile data is securely stored and only shared when you choose to share it.',
                      style: GoogleFonts.lexend(
                        color: _muted,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.lexend(
              color: _muted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.lexend(
            color: _dark,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _divider() => Divider(
    color: const Color(0xFFD0D0DA),
    height: 1,
    thickness: 0.7,
    indent: 16,
    endIndent: 16,
  );
}
