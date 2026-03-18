import 'dart:io';

import 'package:beatrhyz/services/supabase/supabase_avatar_service.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Edit Profile screen.
// User can edit profile in 3 tabs.
class EditProfliePage extends StatefulWidget {
  const EditProfliePage({super.key});

  @override
  State<EditProfliePage> createState() => _EditProfliePageState();
}

class _EditProfliePageState extends State<EditProfliePage> {
  // ✅ CHANGED: Per-user key — same logic as proflie_page.dart.
  // This ensures edit page and profile page always share the same avatar URL.
  String get _avatarUrlKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'profile_avatar_url_$uid';
  }

  final _supabaseAvatarService = SupabaseAvatarService();
  // UI -> SERVICE CONNECTION: Edit page uses this service for user_info table calls.
  final _userInfoService = SupabaseUserInfoService();

  // Controllers for Basic Info tab.
  final _displayNameController = TextEditingController(text: 'Rhythm Nova');
  final _bioController = TextEditingController(
    text: 'Late-night listener • Storytelling through songs',
  );
  final _vibeIdentityController = TextEditingController(text: 'Calm + Deep');

  // Controllers for Favorite Music tab.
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

  // Controllers for Vibe Identity tab.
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

  static const _bgColor = Color(0xFF0B0E14);
  static const _topColor = Color(0xFF0B0E14);
  static const _cardColor = Color(0xFF11141D);
  static const _inputColor = Color(0xFF2B3140);
  static const _primaryColor = Color(0xFF8FA2FF);
  static const _textColor = Colors.white;
  static const _subtitleColor = Color(0xFF9DA3AE);

  TextStyle get _headerStyle => GoogleFonts.lexend();

  @override
  void initState() {
    super.initState();
    debugPrint('🛠️ [EditProfile] Page opened');
    debugPrint('📚 [EditProfile] Initializing avatar + user info');
    // Load avatar URL from local storage.
    _loadSavedAvatar();
    // Load user data from Supabase user_info table.
    _initializeUserInfo();
  }

  @override
  void dispose() {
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
    super.dispose();
  }

  Future<void> _initializeUserInfo() async {
    // Start loading state for page UI.
    debugPrint('🔄 [EditProfile] Loading user info from Supabase');
    setState(() {
      _isPageLoading = true;
    });

    try {
      // This connects to Supabase user_info service.
      // It reads current user row.
      // If row is missing, it creates default row.
      // UI -> SERVICE -> TABLE CONNECTION LINE:
      // `ensureCurrentUserRowExists()` does READ, and WRITE only if row is missing.
      final row = await _userInfoService.ensureCurrentUserRowExists(
        // READ user data, and WRITE a new row only if this user has no row yet.
        displayName: _displayNameController.text,
        bio: _bioController.text,
        vibeIdentity: _vibeIdentityController.text,
      );

      if (!mounted) {
        return;
      }
      // Map Supabase row values into text controllers.
      // These controller values are shown in input fields.
      _displayNameController.text = (row['display_name'] ?? '').toString();
      _bioController.text = (row['bio'] ?? '').toString();
      _vibeIdentityController.text = (row['vibe_identity'] ?? '').toString();
      _beatRhyzIdController.text = (row['beat_rhyz_id'] ?? '').toString();
      _peakVibeHourController.text = (row['peak_vibe_hour'] ?? '').toString();
      _soulTrackController.text = (row['soul_track'] ?? '').toString();
      _instagramIdController.text = (row['instagram_id'] ?? '').toString();
      _facebookIdController.text = (row['facebook_id'] ?? '').toString();
      _telegramIdController.text = (row['telegram_id'] ?? '').toString();
      _mobileNumberController.text = (row['moblie_number'] ?? '').toString();
      debugPrint('✅ [EditProfile] User info populated into controllers');
    } on SupabaseAuthSessionException catch (error) {
      // Show auth/session error message.
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      // Show generic load error message.
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load user data: $error')),
      );
    } finally {
      // Stop loading state at end.
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
        debugPrint('🏁 [EditProfile] User info load finished');
      }
    }
  }

  // Load avatar URL from SharedPreferences.
  // ✅ CHANGED: Uses per-user key so this page shows same avatar as proflie_page.
  Future<void> _loadSavedAvatar() async {
    debugPrint(
      '📦 [EditProfile] Loading saved avatar url from SharedPreferences',
    );
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    setState(() {
      _avatarUrl = prefs.getString(_avatarUrlKey); // ✅ per-user key
    });
    debugPrint('✅ [EditProfile] Saved avatar url load complete');
  }

  // Pick image and upload to Supabase Storage.
  // Then save image URL in user_info.profile field.
  Future<void> _pickAndUpload(ImageSource source) async {
    debugPrint('🖼️ [EditProfile] Opening image picker');
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source);

    if (image == null) {
      debugPrint('⚠️ [EditProfile] Image selection cancelled');
      return;
    }

    setState(() {
      _pickedAvatar = File(image.path);
      _isUploadingAvatar = true;
    });

    try {
      debugPrint('☁️ [EditProfile] Uploading avatar to Supabase');
      // ✅ CHANGED: Pass old URL so service deletes it before uploading new one.
      final uploadedUrl = await _supabaseAvatarService.uploadAvatar(
        file: _pickedAvatar!,
        bucket: 'images',
        folder: 'uploads',
        oldAvatarUrl: _avatarUrl, // delete old file from storage.
      );

      final prefs = await SharedPreferences.getInstance();
      // ✅ CHANGED: Save under per-user key so proflie_page picks it up correctly.
      await prefs.setString(_avatarUrlKey, uploadedUrl);
      // Save same URL into Supabase user_info table.
      // UI -> SERVICE -> TABLE CONNECTION LINE:
      // This call does UPDATE on `profile` column in `user_info`.
      await _userInfoService.updateCurrentUserInfo(
        profileUrl: uploadedUrl,
      ); // UPDATE profile URL in user_info table.
      debugPrint('🧾 [EditProfile] DP URL stored in user info Profile column');

      if (!mounted) {
        return;
      }
      setState(() {
        _avatarUrl = uploadedUrl;
        _pickedAvatar = null;
        _hasProfileUpdates = true;
      });
      debugPrint('✅ [EditProfile] Avatar uploaded and preview updated');
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Avatar upload failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAvatar = false;
        });
      }
    }
  }

  // Save Basic Info fields to Supabase user_info.
  Future<void> _saveBasicInfo() async {
    if (_isSavingBasic) {
      return;
    }

    setState(() {
      _isSavingBasic = true;
    });

    try {
      debugPrint('💾 [EditProfile] Saving Basic Info');
      // Update only these fields in user_info row.
      // UI -> SERVICE -> TABLE CONNECTION LINE:
      // This call does UPDATE for display_name, bio, soul_track.
      await _userInfoService.updateCurrentUserInfo(
        // UPDATE name, bio and vibe identity.
        displayName: _displayNameController.text,
        bio: _bioController.text,
        vibeIdentity: _vibeIdentityController.text,
      );

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
      debugPrint('✅ [EditProfile] Basic Info saved successfully');
      _hasProfileUpdates = true;
      // Return true so profile page can refresh from Supabase.
      Navigator.of(context).pop(true);
    } on SupabaseAuthSessionException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save profile: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isSavingBasic = false;
        });
      }
    }
  }

  // Save Vibe Identity fields to Supabase user_info.
  Future<void> _saveVibeIdentity() async {
    if (_isSavingIdentity) {
      return;
    }

    final beatRhyzId = _beatRhyzIdController.text.trim();
    if (beatRhyzId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('BeatRhyz ID is required')));
      return;
    }

    setState(() {
      _isSavingIdentity = true;
    });

    final peakVibeHourText = _peakVibeHourController.text.trim();
    if (peakVibeHourText.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Peak vibe hour is required')),
      );
      setState(() {
        _isSavingIdentity = false;
      });
      return;
    }

    final peakHour = int.tryParse(peakVibeHourText);
    if (peakHour == null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Peak vibe hour must be a number')),
      );
      setState(() {
        _isSavingIdentity = false;
      });
      return;
    }

    final mobileNumber = int.tryParse(_mobileNumberController.text.trim());

    try {
      debugPrint('🧬 [EditProfile] Saving Vibe Identity');
      // Update identity + social values in user_info row.
      // UI -> SERVICE -> TABLE CONNECTION LINE:
      // This call does UPDATE for beatRhyzId, peakVibeHour, soulTrack, social/mobile fields.
      await _userInfoService.updateCurrentUserInfo(
        // UPDATE vibe, social IDs and contact fields.
        beatRhyzId: beatRhyzId,
        peakVibeHour: peakHour,
        soulTrack: _soulTrackController.text,
        instagramId: _instagramIdController.text,
        facebookId: _facebookIdController.text,
        telegramId: _telegramIdController.text,
        moblieNumber: mobileNumber,
      );

      // DELETE is not used on this page.

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vibe identity updated successfully')),
      );
      debugPrint('✅ [EditProfile] Vibe Identity saved successfully');
      _hasProfileUpdates = true;
      // Return true so profile page can refresh from Supabase.
      Navigator.of(context).pop(true);
    } on DuplicateBeatRhyzIdException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on SupabaseAuthSessionException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save identity: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSavingIdentity = false;
        });
      }
    }
  }

  // Build avatar UI by state: uploading -> local -> network -> icon.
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
              const Icon(Icons.person, size: 48, color: Colors.white70),
        ),
      );
    }

    return const Icon(Icons.person, size: 48, color: Colors.white70);
  }

  // Build Basic Info tab UI.
  Widget _buildBasicInfoTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                'Profile Picture',
                style: _headerStyle.copyWith(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Stack(
                children: [
                  CircleAvatar(
                    radius: 56,
                    backgroundColor: _inputColor,
                    child: SizedBox(
                      width: 112,
                      height: 112,
                      child: _buildAvatar(),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: _primaryColor,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: Colors.white70, width: 1.6),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _PickerButton(
                      label: 'Gallery',
                      icon: Icons.photo_library_outlined,
                      filled: true,
                      onTap: () => _pickAndUpload(ImageSource.gallery),
                      style: _headerStyle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PickerButton(
                      label: 'Camera',
                      icon: Icons.camera_alt_outlined,
                      filled: false,
                      onTap: () => _pickAndUpload(ImageSource.camera),
                      style: _headerStyle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _FieldLabel(title: 'Display Name *', style: _headerStyle),
        const SizedBox(height: 6),
        _InputBox(
          controller: _displayNameController,
          icon: Icons.person,
          hint: 'Enter display name',
          color: _inputColor,
          style: _headerStyle,
        ),
        const SizedBox(height: 10),
        _FieldLabel(title: 'Bio', style: _headerStyle),
        const SizedBox(height: 6),
        _InputBox(
          controller: _bioController,
          icon: Icons.auto_awesome_outlined,
          hint: 'Describe your vibe bio',
          color: _inputColor,
          style: _headerStyle,
        ),
        const SizedBox(height: 10),
        _FieldLabel(title: 'Vibe Identity', style: _headerStyle),
        const SizedBox(height: 6),
        _InputBox(
          controller: _vibeIdentityController,
          icon: Icons.graphic_eq,
          hint: 'e.g. Calm + Deep',
          color: _inputColor,
          style: _headerStyle,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _isSavingBasic ? null : _saveBasicInfo,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSavingBasic
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Save Changes',
                    style: _headerStyle.copyWith(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  // Build Favorite Music tab UI.
  // Note: this section is local only right now.
  Widget _buildFavMusicTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Favorite Music',
          style: _headerStyle.copyWith(
            color: _textColor,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        _EditableMusicCard(
          trackLabel: 'Track 01',
          titleController: _musicOneTitleController,
          artistController: _musicOneArtistController,
          style: _headerStyle,
          cardColor: _cardColor,
          inputColor: _inputColor,
        ),
        const SizedBox(height: 10),
        _EditableMusicCard(
          trackLabel: 'Track 02',
          titleController: _musicTwoTitleController,
          artistController: _musicTwoArtistController,
          style: _headerStyle,
          cardColor: _cardColor,
          inputColor: _inputColor,
        ),
        const SizedBox(height: 10),
        _EditableMusicCard(
          trackLabel: 'Track 03',
          titleController: _musicThreeTitleController,
          artistController: _musicThreeArtistController,
          style: _headerStyle,
          cardColor: _cardColor,
          inputColor: _inputColor,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: () {
              debugPrint('🎵 [EditProfile] Save Music tapped (local only)');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Favorite music updated locally')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Save Music',
              style: _headerStyle.copyWith(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Build Vibe Identity tab UI.
  Widget _buildVibeIdentityTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'VIBE IDENTITY',
          style: _headerStyle.copyWith(
            color: _textColor,
            fontSize: 15,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FieldLabel(title: 'BeatRhyz ID', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _beatRhyzIdController,
                  icon: Icons.key_outlined,
                  hint: 'Enter BeatRhyz ID',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Peak Vibe Hour', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _peakVibeHourController,
                  icon: Icons.schedule,
                  hint: 'Enter peak vibe hour',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Soul Track', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _soulTrackController,
                  icon: Icons.music_note,
                  hint: 'Enter your soul track',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Instagram ID', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _instagramIdController,
                  icon: Icons.alternate_email,
                  hint: 'Enter your Instagram ID',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Facebook ID', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _facebookIdController,
                  icon: Icons.facebook,
                  hint: 'Enter your Facebook ID',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Telegram ID', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _telegramIdController,
                  icon: Icons.send_rounded,
                  hint: 'Enter your Telegram ID',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
              const SizedBox(height: 10),
              _FieldLabel(title: 'Moblie Number', style: _headerStyle),
              const SizedBox(height: 6),
              SizedBox(
                height: 46,
                child: _InputBox(
                  controller: _mobileNumberController,
                  icon: Icons.phone_iphone_outlined,
                  hint: 'Enter your Moblie Number',
                  color: _inputColor,
                  style: _headerStyle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    color: _subtitleColor,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Identity Note',
                      style: _headerStyle.copyWith(
                        color: _textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _InputBox(
                controller: _vibeNoteController,
                icon: Icons.notes,
                hint: 'Enter your vibe identity note',
                color: _inputColor,
                style: _headerStyle,
                maxLines: 3,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton(
            onPressed: _isSavingIdentity ? null : _saveVibeIdentity,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSavingIdentity
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Save Identity',
                    style: _headerStyle.copyWith(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  // Return current selected tab body.
  // Show loader while Supabase data is loading.
  Widget _buildSelectedTabContent() {
    if (_isPageLoading) {
      return const SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator(color: _primaryColor)),
      );
    }

    if (_selectedTabIndex == 0) {
      return _buildBasicInfoTab();
    }
    if (_selectedTabIndex == 1) {
      return _buildFavMusicTab();
    }
    return _buildVibeIdentityTab();
  }

  @override
  Widget build(BuildContext context) {
    // Main page layout: header tabs + selected tab content.
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop(_hasProfileUpdates);
        return false;
      },
      child: Scaffold(
        backgroundColor: _bgColor,
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 40, 14, 14),
              decoration: const BoxDecoration(
                color: _topColor,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            Navigator.of(context).pop(_hasProfileUpdates),
                        icon: const Icon(Icons.arrow_back, color: _textColor),
                      ),
                      Expanded(
                        child: Text(
                          'Edit Profile',
                          textAlign: TextAlign.center,
                          style: _headerStyle.copyWith(
                            color: _textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _TopTab(
                        title: 'Basic Info',
                        active: _selectedTabIndex == 0,
                        onTap: () {
                          debugPrint(
                            '🧭 [EditProfile] Switched to Basic Info tab',
                          );
                          setState(() => _selectedTabIndex = 0);
                        },
                        style: _headerStyle,
                      ),
                      _TopTab(
                        title: 'Fav Music',
                        active: _selectedTabIndex == 1,
                        onTap: () {
                          debugPrint(
                            '🧭 [EditProfile] Switched to Fav Music tab',
                          );
                          setState(() => _selectedTabIndex = 1);
                        },
                        style: _headerStyle,
                      ),
                      _TopTab(
                        title: 'Vibe Identity',
                        active: _selectedTabIndex == 2,
                        onTap: () {
                          debugPrint(
                            '🧭 [EditProfile] Switched to Vibe Identity tab',
                          );
                          setState(() => _selectedTabIndex = 2);
                        },
                        style: _headerStyle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                child: _buildSelectedTabContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.title,
    required this.active,
    required this.onTap,
    required this.style,
  });

  final String title;
  final bool active;
  final VoidCallback onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF4E8DFF);
    const inactiveColor = Color(0xFFB79EA6);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          children: [
            Text(
              title,
              style: style.copyWith(
                color: active ? activeColor : inactiveColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 3,
              width: 70,
              decoration: BoxDecoration(
                color: active ? activeColor : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.title, required this.style});

  final String title;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: style.copyWith(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _InputBox extends StatelessWidget {
  const _InputBox({
    required this.controller,
    required this.icon,
    required this.hint,
    required this.color,
    required this.style,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final Color color;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: style.copyWith(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: const Color(0xFF8FA2FF), size: 20),
          hintText: hint,
          hintStyle: style.copyWith(color: Colors.white54, fontSize: 14),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            vertical: maxLines > 1 ? 12 : 14,
          ),
        ),
      ),
    );
  }
}

class _EditableMusicCard extends StatelessWidget {
  const _EditableMusicCard({
    required this.trackLabel,
    required this.titleController,
    required this.artistController,
    required this.style,
    required this.cardColor,
    required this.inputColor,
  });

  final String trackLabel;
  final TextEditingController titleController;
  final TextEditingController artistController;
  final TextStyle style;
  final Color cardColor;
  final Color inputColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trackLabel,
            style: style.copyWith(
              color: const Color(0xFF9DA3AE),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _InputBox(
            controller: titleController,
            icon: Icons.music_note,
            hint: 'Track title',
            color: inputColor,
            style: style,
          ),
          const SizedBox(height: 8),
          _InputBox(
            controller: artistController,
            icon: Icons.person_outline,
            hint: 'Artist names',
            color: inputColor,
            style: style,
          ),
        ],
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
    required this.style,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF8FA2FF);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: filled ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor, width: 1.6),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: filled ? Colors.white : primaryColor, size: 19),
            const SizedBox(width: 8),
            Text(
              label,
              style: style.copyWith(
                color: filled ? Colors.white : primaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}