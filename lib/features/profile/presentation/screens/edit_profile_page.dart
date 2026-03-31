import 'dart:async';
import 'dart:io';

import 'package:beatrhyz/services/supabase/supabase_avatar_service.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditProfliePage extends StatefulWidget {
  const EditProfliePage({super.key});

  @override
  State<EditProfliePage> createState() => _EditProfliePageState();
}

class _EditProfliePageState extends State<EditProfliePage> {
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

  final _displayNameController = TextEditingController(text: 'Rhythm Nova');
  final _bioController = TextEditingController(
    text: 'Late-night listener • Storytelling through songs',
  );
  final _vibeIdentityController = TextEditingController(text: 'Calm + Deep');
  final _musicOneTitleController = TextEditingController(text: 'Lunar Waves');
  final _musicOneArtistController = TextEditingController(
    text: 'Aria Vein, Nova Drifts',
  );
  final _musicTwoTitleController = TextEditingController(
    text: 'Afterlight Echo',
  );
  final _musicTwoArtistController = TextEditingController(
    text: 'The Silent Frequency',
  );
  final _musicThreeTitleController = TextEditingController(
    text: 'Velvet Pulse',
  );
  final _musicThreeArtistController = TextEditingController(
    text: 'Midnight Harbor',
  );
  final _beatRhyzIdController = TextEditingController();
  final _peakVibeHourController = TextEditingController(text: '10PM - 1AM');
  final _soulTrackController = TextEditingController(text: 'Neelothi');
  final _instagramIdController = TextEditingController();
  final _facebookIdController = TextEditingController();
  final _telegramIdController = TextEditingController();
  final _mobileNumberController = TextEditingController();
  final _vibeNoteController = TextEditingController(
    text:
        'Your vibe identity appears first when someone opens your profile card in chat.',
  );

  String? _avatarUrl;
  File? _pickedAvatar;
  bool _isUploadingAvatar = false;
  bool _isPageLoading = false;
  bool _isSavingBasic = false;
  bool _isSavingIdentity = false;
  bool _hasProfileUpdates = false;
  int _selectedTabIndex = 0;
  Timer? _beatRhyzIdDebounce;
  String _currentBeatRhyzId = '';
  bool _isCheckingBeatRhyzId = false;
  bool _isBeatRhyzIdAvailable = true;
  String? _beatRhyzIdError;

  Future<void> _syncSearchIndexToFirestore({
    String? displayName,
    String? beatRhyzId,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return;
    }

    final updates = <String, dynamic>{'lastSeen': FieldValue.serverTimestamp()};

    if (displayName != null) {
      updates['displayName'] = displayName.trim();
    }
    if (beatRhyzId != null) {
      updates['beatrhyzId'] = _userInfoService.normalizeBeatRhyzId(beatRhyzId);
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(updates, SetOptions(merge: true));
  }

  @override
  void initState() {
    super.initState();
    _loadSavedAvatar();
    _initializeUserInfo();
    _beatRhyzIdController.addListener(_onBeatRhyzIdChanged);
  }

  @override
  void dispose() {
    _beatRhyzIdDebounce?.cancel();
    _displayNameController.dispose();
    _bioController.dispose();
    _vibeIdentityController.dispose();
    _musicOneTitleController.dispose();
    _musicOneArtistController.dispose();
    _musicTwoTitleController.dispose();
    _musicTwoArtistController.dispose();
    _musicThreeTitleController.dispose();
    _musicThreeArtistController.dispose();
    _beatRhyzIdController.dispose();
    _peakVibeHourController.dispose();
    _soulTrackController.dispose();
    _instagramIdController.dispose();
    _facebookIdController.dispose();
    _telegramIdController.dispose();
    _mobileNumberController.dispose();
    _vibeNoteController.dispose();
    _beatRhyzIdController.removeListener(_onBeatRhyzIdChanged);
    super.dispose();
  }

  Future<void> _initializeUserInfo() async {
    setState(() => _isPageLoading = true);
    try {
      final row = await _userInfoService.ensureCurrentUserRowExists(
        displayName: _displayNameController.text,
        bio: _bioController.text,
        vibeIdentity: _vibeIdentityController.text,
      );
      if (!mounted) return;
      _displayNameController.text = (row['display_name'] ?? '').toString();
      _bioController.text = (row['bio'] ?? '').toString();
      _vibeIdentityController.text = (row['vibe_identity'] ?? '').toString();
      final loadedBeatRhyzId = (row['beat_rhyz_id'] ?? '').toString();
      _beatRhyzIdController.text = _userInfoService.normalizeBeatRhyzId(
        loadedBeatRhyzId,
      );
      _peakVibeHourController.text = (row['peak_vibe_hour'] ?? '').toString();
      _soulTrackController.text = (row['soul_track'] ?? '').toString();
      _instagramIdController.text = (row['instagram_id'] ?? '').toString();
      _facebookIdController.text = (row['facebook_id'] ?? '').toString();
      _telegramIdController.text = (row['telegram_id'] ?? '').toString();
      _mobileNumberController.text = (row['moblie_number'] ?? '').toString();
      _currentBeatRhyzId = _userInfoService.normalizeBeatRhyzId(
        _beatRhyzIdController.text,
      );
    } on SupabaseAuthSessionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load user data: $e')));
    } finally {
      if (mounted) setState(() => _isPageLoading = false);
    }
  }

  void _onBeatRhyzIdChanged() {
    _beatRhyzIdDebounce?.cancel();
    final raw = _beatRhyzIdController.text.trim();

    if (raw.isEmpty) {
      if (!mounted) return;
      setState(() {
        _beatRhyzIdError = 'BeatRhyz ID is required';
        _isBeatRhyzIdAvailable = false;
        _isCheckingBeatRhyzId = false;
      });
      return;
    }

    final formatError = _userInfoService.validateBeatRhyzId(raw);
    if (formatError != null) {
      if (!mounted) return;
      setState(() {
        _beatRhyzIdError = formatError;
        _isBeatRhyzIdAvailable = false;
        _isCheckingBeatRhyzId = false;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _beatRhyzIdError = null;
      _isCheckingBeatRhyzId = true;
    });

    _beatRhyzIdDebounce = Timer(const Duration(milliseconds: 450), () async {
      final normalized = _userInfoService.normalizeBeatRhyzId(raw);
      if (normalized == _currentBeatRhyzId) {
        if (!mounted) return;
        setState(() {
          _isCheckingBeatRhyzId = false;
          _isBeatRhyzIdAvailable = true;
          _beatRhyzIdError = null;
        });
        return;
      }

      try {
        final available = await _userInfoService
            .isBeatRhyzIdAvailableForCurrentUser(normalized);
        if (!mounted) return;
        setState(() {
          _isCheckingBeatRhyzId = false;
          _isBeatRhyzIdAvailable = available;
          _beatRhyzIdError = available
              ? null
              : 'This BeatRhyz ID is already taken';
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isCheckingBeatRhyzId = false;
          _isBeatRhyzIdAvailable = false;
          _beatRhyzIdError = 'Unable to check availability right now';
        });
      }
    });
  }

  Future<void> _loadSavedAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _avatarUrl = prefs.getString(_avatarUrlKey));
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source);
    if (image == null) return;
    setState(() {
      _pickedAvatar = File(image.path);
      _isUploadingAvatar = true;
    });
    try {
      final uploadedUrl = await _supabaseAvatarService.uploadAvatar(
        file: _pickedAvatar!,
        bucket: 'images',
        folder: 'uploads',
        oldAvatarUrl: _avatarUrl,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarUrlKey, uploadedUrl);
      await _userInfoService.updateCurrentUserInfo(profileUrl: uploadedUrl);
      if (!mounted) return;
      setState(() {
        _avatarUrl = uploadedUrl;
        _pickedAvatar = null;
        _hasProfileUpdates = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Avatar upload failed: $e')));
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _saveBasicInfo() async {
    if (_isSavingBasic) return;
    setState(() => _isSavingBasic = true);
    try {
      await _userInfoService.updateCurrentUserInfo(
        displayName: _displayNameController.text,
        bio: _bioController.text,
        vibeIdentity: _vibeIdentityController.text,
      );
      await _syncSearchIndexToFirestore(
        displayName: _displayNameController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
      _hasProfileUpdates = true;
      Navigator.of(context).pop(true);
    } on SupabaseAuthSessionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save profile: $e')));
    } finally {
      if (mounted) setState(() => _isSavingBasic = false);
    }
  }

  Future<void> _saveVibeIdentity() async {
    if (_isSavingIdentity) return;
    final beatRhyzIdRaw = _beatRhyzIdController.text.trim();
    final beatRhyzId = _userInfoService.normalizeBeatRhyzId(beatRhyzIdRaw);
    if (beatRhyzId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('BeatRhyz ID is required')));
      return;
    }
    final validationError = _userInfoService.validateBeatRhyzId(beatRhyzId);
    if (validationError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(validationError)));
      return;
    }
    if (!_isBeatRhyzIdAvailable && beatRhyzId != _currentBeatRhyzId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an available BeatRhyz ID')),
      );
      return;
    }
    final peakText = _peakVibeHourController.text.trim();
    if (peakText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Peak vibe hour is required')),
      );
      return;
    }
    final peakHour = int.tryParse(peakText);
    if (peakHour == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Peak vibe hour must be a number')),
      );
      return;
    }
    setState(() => _isSavingIdentity = true);
    try {
      await _userInfoService.updateCurrentUserInfo(
        beatRhyzId: beatRhyzId,
        peakVibeHour: peakHour,
        soulTrack: _soulTrackController.text,
        instagramId: _instagramIdController.text,
        facebookId: _facebookIdController.text,
        telegramId: _telegramIdController.text,
        moblieNumber: int.tryParse(_mobileNumberController.text.trim()),
      );
      await _syncSearchIndexToFirestore(beatRhyzId: beatRhyzId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vibe identity updated successfully')),
      );
      _currentBeatRhyzId = beatRhyzId;
      _hasProfileUpdates = true;
      Navigator.of(context).pop(true);
    } on InvalidBeatRhyzIdException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on DuplicateBeatRhyzIdException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on SupabaseAuthSessionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save identity: $e')));
    } finally {
      if (mounted) setState(() => _isSavingIdentity = false);
    }
  }

  Widget _buildAvatar() {
    if (_isUploadingAvatar) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: Colors.white,
          ),
        ),
      );
    }
    if (_pickedAvatar != null) {
      return ClipOval(child: Image.file(_pickedAvatar!, fit: BoxFit.cover));
    }
    if (_avatarUrl != null) {
      return ClipOval(
        child: Image.network(
          _avatarUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, size: 48, color: _muted),
        ),
      );
    }
    return Icon(Icons.person, size: 48, color: _muted);
  }

  // ── Neu helpers ──
  Widget _neuCard({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(14),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.white.withOpacity(0.90),
          blurRadius: 10,
          offset: const Offset(-3, -3),
        ),
        BoxShadow(
          color: const Color(0xFFA8A8B8).withOpacity(0.35),
          blurRadius: 10,
          offset: const Offset(3, 3),
        ),
        BoxShadow(
          color: const Color(0xFF5E8BFF).withOpacity(0.08),
          blurRadius: 14,
          offset: const Offset(2, 4),
        ),
      ],
    ),
    child: child,
  );

  Widget _neuSaveBtn({
    required String label,
    required bool loading,
    required VoidCallback? onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 50,
      decoration: BoxDecoration(
        color: _accent,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(-3, -3),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.30),
            blurRadius: 14,
            offset: const Offset(4, 6),
          ),
          BoxShadow(
            color: const Color(0xFF9B6BFF).withOpacity(0.18),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.lexend(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    ),
  );

  Widget _inputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    int maxLines = 1,
  }) => Container(
    decoration: BoxDecoration(
      color: _bg,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.white.withOpacity(0.90),
          blurRadius: 6,
          offset: const Offset(-2, -2),
        ),
        BoxShadow(
          color: const Color(0xFFA8A8B8).withOpacity(0.35),
          blurRadius: 6,
          offset: const Offset(2, 2),
        ),
      ],
    ),
    child: TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.lexend(color: _dark, fontSize: 14),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: _accent, size: 18),
        hintText: hint,
        hintStyle: GoogleFonts.lexend(
          color: _muted.withOpacity(0.6),
          fontSize: 13,
        ),
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: maxLines > 1 ? 12 : 14),
      ),
    ),
  );

  Widget _fieldLabel(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      title,
      style: GoogleFonts.lexend(
        color: _dark,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  // ── Tabs ──
  Widget _buildBasicInfoTab() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Avatar card
      _neuCard(
        child: Column(
          children: [
            Text(
              'Profile Picture',
              style: GoogleFonts.lexend(
                color: _dark,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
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
                        color: const Color(0xFFA8A8B8).withOpacity(0.45),
                        blurRadius: 8,
                        offset: const Offset(3, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(child: _buildAvatar()),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: _accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: _surface, width: 2),
                    ),
                    child: const Icon(
                      Icons.edit,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _pickerBtn(
                    label: 'Gallery',
                    icon: Icons.photo_library_outlined,
                    filled: true,
                    onTap: () => _pickAndUpload(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _pickerBtn(
                    label: 'Camera',
                    icon: Icons.camera_alt_outlined,
                    filled: false,
                    onTap: () => _pickAndUpload(ImageSource.camera),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _neuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fieldLabel('Display Name *'),
            _inputField(
              controller: _displayNameController,
              icon: Icons.person_outline_rounded,
              hint: 'Enter display name',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Bio'),
            _inputField(
              controller: _bioController,
              icon: Icons.auto_awesome_outlined,
              hint: 'Describe your vibe bio',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Vibe Identity'),
            _inputField(
              controller: _vibeIdentityController,
              icon: Icons.graphic_eq_rounded,
              hint: 'e.g. Calm + Deep',
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _neuSaveBtn(
        label: 'Save Changes',
        loading: _isSavingBasic,
        onTap: _isSavingBasic ? null : _saveBasicInfo,
      ),
    ],
  );

  Widget _buildFavMusicTab() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Favorite Music',
        style: GoogleFonts.lexend(
          color: _dark,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      _musicCard(
        'Track 01',
        _musicOneTitleController,
        _musicOneArtistController,
      ),
      const SizedBox(height: 10),
      _musicCard(
        'Track 02',
        _musicTwoTitleController,
        _musicTwoArtistController,
      ),
      const SizedBox(height: 10),
      _musicCard(
        'Track 03',
        _musicThreeTitleController,
        _musicThreeArtistController,
      ),
      const SizedBox(height: 16),
      _neuSaveBtn(
        label: 'Save Music',
        loading: false,
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Favorite music updated locally')),
        ),
      ),
    ],
  );

  Widget _musicCard(
    String label,
    TextEditingController title,
    TextEditingController artist,
  ) => _neuCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lexend(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _inputField(
          controller: title,
          icon: Icons.music_note_rounded,
          hint: 'Track title',
        ),
        const SizedBox(height: 8),
        _inputField(
          controller: artist,
          icon: Icons.person_outline_rounded,
          hint: 'Artist names',
        ),
      ],
    ),
  );

  Widget _buildVibeIdentityTab() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fieldLabel('BeatRhyz ID'),
            _inputField(
              controller: _beatRhyzIdController,
              icon: Icons.tag_rounded,
              hint: '#your_id',
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (_isCheckingBeatRhyzId)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    _beatRhyzIdError == null
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    size: 15,
                    color: _beatRhyzIdError == null
                        ? const Color(0xFF2E9E75)
                        : const Color(0xFFE05C5C),
                  ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _isCheckingBeatRhyzId
                        ? 'Checking availability...'
                        : (_beatRhyzIdError ?? 'BeatRhyz ID is available'),
                    style: GoogleFonts.lexend(
                      fontSize: 11,
                      color: _beatRhyzIdError == null
                          ? const Color(0xFF2E9E75)
                          : const Color(0xFFE05C5C),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _fieldLabel('Peak Vibe Hour'),
            _inputField(
              controller: _peakVibeHourController,
              icon: Icons.schedule_rounded,
              hint: 'Enter peak vibe hour',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Soul Track'),
            _inputField(
              controller: _soulTrackController,
              icon: Icons.music_note_rounded,
              hint: 'Enter your soul track',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Instagram ID'),
            _inputField(
              controller: _instagramIdController,
              icon: Icons.alternate_email_rounded,
              hint: 'Enter your Instagram ID',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Facebook ID'),
            _inputField(
              controller: _facebookIdController,
              icon: Icons.facebook_rounded,
              hint: 'Enter your Facebook ID',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Telegram ID'),
            _inputField(
              controller: _telegramIdController,
              icon: Icons.send_rounded,
              hint: 'Enter your Telegram ID',
            ),
            const SizedBox(height: 12),
            _fieldLabel('Mobile Number'),
            _inputField(
              controller: _mobileNumberController,
              icon: Icons.phone_iphone_outlined,
              hint: 'Enter your Mobile Number',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _neuCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: _accent, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Identity Note',
                  style: GoogleFonts.lexend(
                    color: _dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _inputField(
              controller: _vibeNoteController,
              icon: Icons.notes_rounded,
              hint: 'Enter your vibe identity note',
              maxLines: 3,
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _neuSaveBtn(
        label: 'Save Identity',
        loading: _isSavingIdentity,
        onTap: _isSavingIdentity ? null : _saveVibeIdentity,
      ),
    ],
  );

  Widget _pickerBtn({
    required String label,
    required IconData icon,
    required bool filled,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 46,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(filled ? 0.10 : 0.90),
            blurRadius: 6,
            offset: const Offset(-2, -2),
          ),
          BoxShadow(
            color: const Color(0xFFA8A8B8).withOpacity(filled ? 0.30 : 0.35),
            blurRadius: 6,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _accent, size: 17),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.lexend(
              color: _accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildSelectedTabContent() {
    if (_isPageLoading) {
      return SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator(color: _accent)),
      );
    }
    if (_selectedTabIndex == 0) return _buildBasicInfoTab();
    if (_selectedTabIndex == 1) return _buildFavMusicTab();
    return _buildVibeIdentityTab();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop(_hasProfileUpdates);
        return false;
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            // ── Header ──
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: _surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.90),
                    blurRadius: 10,
                    offset: const Offset(-3, -3),
                  ),
                  BoxShadow(
                    color: const Color(0xFFA8A8B8).withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(3, 3),
                  ),
                  BoxShadow(
                    color: const Color(0xFF7C5CFC).withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    children: [
                      // Back + title
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () =>
                                Navigator.of(context).pop(_hasProfileUpdates),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: [
                                  const BoxShadow(
                                    color: Colors.white,
                                    blurRadius: 6,
                                    offset: Offset(-3, -3),
                                  ),
                                  BoxShadow(
                                    color: const Color(
                                      0xFFC0C0CC,
                                    ).withOpacity(0.65),
                                    blurRadius: 6,
                                    offset: const Offset(3, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: _dark,
                                size: 16,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Edit Profile',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 38),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Tabs
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _tabItem('Basic Info', 0),
                          _tabItem('Fav Music', 1),
                          _tabItem('Vibe Identity', 2),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
            ),

            // ── Body ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: _buildSelectedTabContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabItem(String title, int index) {
    final active = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: Column(
        children: [
          Text(
            title,
            style: GoogleFonts.lexend(
              color: active ? _accent : _muted,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: 64,
            decoration: BoxDecoration(
              color: active ? _accent : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}
