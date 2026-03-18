import 'dart:io';

import 'package:beatrhyz/auth/share.dart';
import 'package:beatrhyz/drawer/edit_proflie.dart';
import 'package:beatrhyz/qr_code/qr_generator.dart';
import 'package:beatrhyz/qr_code/qr_scanner.dart';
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
  // ✅ CHANGED: Per-user avatar key using Firebase UID.
  // Old: static const _avatarUrlKey = 'profile_avatar_url';
  // New: each user gets their own key → 'profile_avatar_url_<uid>'
  // So switching accounts will never bleed avatar from one user to another.
  String get _avatarUrlKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'profile_avatar_url_$uid';
  }

  // Service for avatar upload to Supabase Storage.
  final _supabaseAvatarService = SupabaseAvatarService();
  // Service for read/write in Supabase user_info table.
  // UI -> SERVICE CONNECTION: Profile page reads values using this service.
  final _userInfoService = SupabaseUserInfoService();

  // Profile values shown on screen.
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

  // Avatar states: local file preview + uploaded URL.
  File? _avatarFile;
  String? _avatarUrl;
  bool _isAvatarUploading = false;
  int _avatarRefreshToken = 0;

  // Static favorite music list (local only UI data).
  final List<Map<String, String>> _favMusic = const [
    {
      'title': 'Neelothi (From "Sirai")',
      'artist': 'Sooraj Santhosh, Chinmayi, Justin',
    },
    {'title': 'Adada Mazhaida', 'artist': 'Yuvan Shankar Raja, Rahul Nambiar'},
    {'title': 'Pottala Muttaye', 'artist': 'Santhosh Narayanan, Sublahshini'},
  ];

  // Reusable font style.
  TextStyle get _headerStyle => GoogleFonts.lexend();

  // Show social section only when any social field has value.
  bool get _hasSocialIds {
    return _instagramId.trim().isNotEmpty ||
        _facebookId.trim().isNotEmpty ||
        _telegramId.trim().isNotEmpty ||
        (_mobileNumber.trim().isNotEmpty && _mobileNumber.trim() != '0');
  }

  // Update avatar loading state in one place.
  // true  -> show loading spinner
  // false -> hide loading spinner
  void _setAvatarLoading(bool value) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isAvatarUploading = value;
    });
  }

  // Build avatar by priority:
  // 1) uploading spinner
  // 2) local picked image
  // 3) uploaded network image
  // 4) default person icon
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
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) {
              return child;
            }
            return const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.person, size: 34, color: Colors.white70),
        ),
      );
    }

    return const Icon(Icons.person, size: 34, color: Colors.white70);
  }

  @override
  void initState() {
    super.initState();
    debugPrint('🚀 Profile page initialized');
    // Load avatar URL from local storage.
    _loadSavedAvatar();
    // Load profile data from Supabase user_info table.
    _loadUserInfo();
  }

  // Read current user data from Supabase user_info.
  // If row does not exist, service creates default row.
  Future<void> _loadUserInfo() async {
    try {
      final row = await _userInfoService.ensureCurrentUserRowExists(
        displayName: _displayName,
        bio: _bio,
        vibeIdentity: _vibeIdentity,
      );

      if (!mounted) {
        return;
      }
      setState(() {
        _displayName = (row['display_name'] ?? _displayName).toString();
        _bio = (row['bio'] ?? _bio).toString();
        _vibeIdentity = (row['vibe_identity'] ?? _vibeIdentity).toString();
        _beatRhyzId = (row['beat_rhyz_id'] ?? _beatRhyzId).toString();
        _peakVibeHour = (row['peak_vibe_hour'] ?? _peakVibeHour).toString();
        _instagramId = (row['instagram_id'] ?? '').toString();
        _facebookId = (row['facebook_id'] ?? '').toString();
        _telegramId = (row['telegram_id'] ?? '').toString();
        _mobileNumber = (row['moblie_number'] ?? '').toString();
        _profileUrl = row['profile_url']?.toString();
      });
      debugPrint('✅ Profile data synced from Supabase');
    } catch (error) {
      debugPrint('❌ Failed to sync profile data: $error');
    }
  }

  // Open edit page and wait for result.
  // If edit page returns true, reload latest data.
  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const EditProfliePage()));

    if (updated == true) {
      await _loadSavedAvatar();
      await _loadUserInfo();
      debugPrint('🔄 Profile refreshed after Edit Profile changes');
    }
  }

  // Open QR page and pass current profile data.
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

  // Open scanner page for scanning QR code.
  Future<void> _openQrScannerPage() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const QrScannerPage()));
  }

  // ✅ CHANGED: Uses _avatarUrlKey getter (per-user key with Firebase UID).
  // User A logs in → loads 'profile_avatar_url_uidA'
  // User B logs in → loads 'profile_avatar_url_uidB'
  // No cross-account avatar bleed.
  Future<void> _loadSavedAvatar() async {
    debugPrint('📦 Loading saved avatar URL from local storage...');
    final prefs = await SharedPreferences.getInstance();
    final savedAvatarUrl = prefs.getString(_avatarUrlKey);
    if (!mounted) {
      return;
    }
    setState(() {
      _avatarUrl = savedAvatarUrl;
    });
    debugPrint(
      savedAvatarUrl != null
          ? '✅ Saved avatar URL loaded'
          : 'ℹ️ No saved avatar URL found',
    );
  }

  // Pick image from gallery and upload to Supabase Storage.
  // Save returned URL in local storage for fast load.
  Future<void> _pickAndUploadAvatar() async {
    debugPrint('🖼️ Opening gallery picker...');
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image == null) {
      debugPrint('⚠️ Image selection cancelled by user');
      return;
    }

    final file = File(image.path);
    setState(() {
      _avatarFile = file;
      _avatarRefreshToken++;
    });
    debugPrint('📸 Local preview updated: ${image.path}');
    _setAvatarLoading(true);

    try {
      // Upload selected image file to Supabase bucket.
      // ✅ CHANGED: Pass old URL so service deletes it before uploading new one.
      final uploadedUrl = await _supabaseAvatarService.uploadAvatar(
        file: _avatarFile!,
        bucket: 'images',
        folder: 'uploads',
        oldAvatarUrl: _avatarUrl, // delete old file from storage.
      );
      final prefs = await SharedPreferences.getInstance();
      // ✅ CHANGED: Save under per-user key so other accounts are not affected.
      await prefs.setString(_avatarUrlKey, uploadedUrl);
      debugPrint('🔗 Public URL generated and saved locally for this user');

      // ✅ ADDED: Save new avatar URL into Supabase user_info profile column.
      await _userInfoService.updateCurrentUserInfo(
        profileUrl: uploadedUrl,
      );
      debugPrint('📸 Profile URL updated in Supabase user_info');

      if (!mounted) {
        return;
      }
      setState(() {
        _avatarFile = null;
        _avatarUrl = uploadedUrl;
        _avatarRefreshToken++;
      });
      debugPrint('✅ Avatar upload and UI refresh completed');
    } catch (e) {
      debugPrint('❌ Avatar upload failed: $e');
    } finally {
      _setAvatarLoading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Screen colors.
    const bgColor = Color(0xFF0B0E14);
    const cardColor = Color(0xFF11141D);
    const titleColor = Colors.white;
    const subtitleColor = Color(0xFF9DA3AE);
    const accentColor = Color(0xFF8FA2FF);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        centerTitle: true,
        title: Text('Profile', style: _headerStyle.copyWith(fontSize: 18)),
        backgroundColor: bgColor,
        actions: [
          IconButton(
            onPressed: _openEditProfile,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: _openQrScannerPage,
            icon: const Icon(Icons.qr_code_scanner_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: _pickAndUploadAvatar,
                    borderRadius: BorderRadius.circular(40),
                    child: Stack(
                      children: [
                        CircleAvatar(
                          key: ValueKey('avatar_$_avatarRefreshToken'),
                          radius: 32,
                          backgroundColor: Color(0xFF2B3140),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: _buildAvatarContent(),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: accentColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.add,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _displayName,
                          style: _headerStyle.copyWith(
                            color: titleColor,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _bio,
                          style: const TextStyle(
                            color: subtitleColor,
                            height: 1.35,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: InkWell(
                      onTap: () {},
                      borderRadius: BorderRadius.circular(10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.person_add_alt_1,
                            size: 17,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Invite Friends',
                            style: _headerStyle.copyWith(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => shareProfile(
                      context: context,
                      displayName: _displayName,
                      vibeIdentity: _vibeIdentity,
                      beatRhyzId: _beatRhyzId,
                      profileUrl: _profileUrl,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.share_outlined,
                            color: accentColor,
                            size: 17,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Share',
                            style: _headerStyle.copyWith(
                              color: accentColor,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: _openQrPage,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.qr_code_2,
                          color: accentColor,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Favorite Music',
              style: _headerStyle.copyWith(color: titleColor, fontSize: 17),
            ),
            const SizedBox(height: 8),
            ..._favMusic.map((song) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C3343),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Icon(
                        Icons.music_note,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song['title']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: titleColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            song['artist']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: subtitleColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.more_vert,
                        color: subtitleColor,
                        size: 20,
                      ),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
            Text(
              'VIBE IDENTITY',
              style: _headerStyle.copyWith(
                color: titleColor,
                fontSize: 15,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  _UserInfoRow(
                    label: 'BeatRhyz ID',
                    value: _beatRhyzId.trim().isEmpty ? '--' : _beatRhyzId,
                  ),
                  _UserInfoRow(
                    label: 'Vibe Identity',
                    value: _vibeIdentity.trim().isEmpty ? '--' : _vibeIdentity,
                  ),
                  _UserInfoRow(
                    label: 'Peak Vibe Hour',
                    value: _peakVibeHour.trim().isEmpty ? '--' : _peakVibeHour,
                  ),
                ],
              ),
            ),
            if (_hasSocialIds) ...[
              const SizedBox(height: 10),
              Text(
                'SOCIAL IDS',
                style: _headerStyle.copyWith(
                  color: titleColor,
                  fontSize: 15,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    if (_instagramId.trim().isNotEmpty)
                      _UserInfoRow(label: 'Instagram ID', value: _instagramId),
                    if (_facebookId.trim().isNotEmpty)
                      _UserInfoRow(label: 'Facebook ID', value: _facebookId),
                    if (_telegramId.trim().isNotEmpty)
                      _UserInfoRow(label: 'Telegram ID', value: _telegramId),
                    if (_mobileNumber.trim().isNotEmpty &&
                        _mobileNumber.trim() != '0')
                      _UserInfoRow(
                        label: 'Moblie Number',
                        value: _mobileNumber,
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                    '🎵 BeatRhyz — Where Music Meets Your Vibe.\n🔒 Your profile data is securely stored and only shared when you choose to share it. We do not share your personal information with third parties.',
                      style: const TextStyle(
                        color: subtitleColor,
                        fontSize: 13,
                        height: 1.35,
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
}

class _UserInfoRow extends StatelessWidget {
  const _UserInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    const lineColor = Color(0xFF262B36);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: lineColor, width: 0.7)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFB3B8C4),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}