import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UserProfileSearchScreen extends StatefulWidget {
  const UserProfileSearchScreen({required this.displayName, super.key});

  final String displayName;

  @override
  State<UserProfileSearchScreen> createState() =>
      _UserProfileSearchScreenState();
}

class _UserProfileSearchScreenState extends State<UserProfileSearchScreen> {
  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark = Color(0xFF2C2C3E);
  static const Color _muted = Color(0xFF9898A8);
  static const Color _accent = Color(0xFF6060A0);

  final _userInfoService = SupabaseUserInfoService();

  late Future<Map<String, dynamic>?> _userProfileFuture;

  @override
  void initState() {
    super.initState();
    _userProfileFuture = _userInfoService.getUserInfoByDisplayName(
      widget.displayName,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _dark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'User Profile',
          style: GoogleFonts.poppins(
            color: _dark,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _userProfileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: _muted, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading profile',
                    style: GoogleFonts.poppins(
                      color: _dark,
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: GoogleFonts.poppins(color: _muted, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final user = snapshot.data;
          if (user == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.person_off_outlined,
                    color: _muted,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'User not found',
                    style: GoogleFonts.poppins(
                      color: _dark,
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No user found with name "${widget.displayName}"',
                    style: GoogleFonts.poppins(color: _muted, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: _surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: _accent, width: 2),
                  ),
                  child:
                      (user['profile_url'] != null &&
                          user['profile_url'].toString().isNotEmpty)
                      ? ClipOval(
                          child: Image.network(
                            user['profile_url'],
                            fit: BoxFit.cover,
                            loadingBuilder: (_, child, progress) {
                              return progress == null
                                  ? child
                                  : const Center(
                                      child: SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: _accent,
                                        ),
                                      ),
                                    );
                            },
                            errorBuilder: (_, __, ___) {
                              return const Icon(
                                Icons.person,
                                color: _accent,
                                size: 50,
                              );
                            },
                          ),
                        )
                      : const Icon(Icons.person, color: _accent, size: 50),
                ),
                const SizedBox(height: 24),

                // Display Name
                Text(
                  user['display_name'] ?? 'Unknown User',
                  style: GoogleFonts.poppins(
                    color: _dark,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),

                // Bio
                if (user['bio'] != null && user['bio'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      user['bio'],
                      style: GoogleFonts.poppins(color: _muted, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 24),

                // Info Cards
                _buildInfoCard(
                  'Vibe Identity',
                  user['vibe_identity'] ?? 'Not set',
                ),
                const SizedBox(height: 12),
                _buildInfoCard(
                  'BeatRhyz ID',
                  user['beat_rhyz_id'] ?? 'Not set',
                ),
                const SizedBox(height: 12),
                _buildInfoCard(
                  'Peak Vibe Hour',
                  (user['peak_vibe_hour'] ?? 'Not set').toString(),
                ),
                const SizedBox(height: 24),

                // Social IDs
                if (_hasSocialIds(user)) ...[
                  Text(
                    'Connect',
                    style: GoogleFonts.poppins(
                      color: _dark,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSocialInfo('Instagram', user['instagram_id']),
                  const SizedBox(height: 8),
                  _buildSocialInfo('Facebook', user['facebook_id']),
                  const SizedBox(height: 8),
                  _buildSocialInfo('Telegram', user['telegram_id']),
                  const SizedBox(height: 8),
                  _buildSocialInfo('Mobile', user['mobile_number']),
                ] else
                  Text(
                    'No social links provided',
                    style: GoogleFonts.poppins(color: _muted, fontSize: 14),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _hasSocialIds(Map<String, dynamic> user) {
    return (user['instagram_id']?.toString().trim().isNotEmpty ?? false) ||
        (user['facebook_id']?.toString().trim().isNotEmpty ?? false) ||
        (user['telegram_id']?.toString().trim().isNotEmpty ?? false) ||
        (user['mobile_number']?.toString().trim().isNotEmpty ?? false);
  }

  Widget _buildInfoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              color: _dark,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialInfo(String platform, dynamic value) {
    final displayValue = value?.toString().trim() ?? '';
    if (displayValue.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Text(
              platform,
              style: GoogleFonts.poppins(color: _muted, fontSize: 14),
            ),
            const Spacer(),
            Text(
              'Not provided',
              style: GoogleFonts.poppins(color: _muted, fontSize: 12),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            platform,
            style: GoogleFonts.poppins(
              color: _dark,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            displayValue,
            style: GoogleFonts.poppins(
              color: _accent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
