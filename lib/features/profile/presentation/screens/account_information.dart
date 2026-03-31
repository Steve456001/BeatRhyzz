import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AccountInformationPage extends StatefulWidget {
  const AccountInformationPage({super.key});

  @override
  State<AccountInformationPage> createState() => _AccountInformationPageState();
}

class _AccountInformationPageState extends State<AccountInformationPage>
    with SingleTickerProviderStateMixin {
  // ── Palette (same as login/home) ──
  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark = Color(0xFF2C2C3E);
  static const Color _muted = Color(0xFF9898A8);
  static const Color _accent = Color(0xFF6060A0);

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  User? _firebaseUser;
  bool _isEmailVisible = false;
  bool _isBeatRhyzIdVisible = false;
  String _beatRhyzId = '—';
  String? _avatarUrl;
  String _profileDisplayName = '';

  final _userInfoService = SupabaseUserInfoService();

  @override
  void initState() {
    super.initState();
    _firebaseUser = FirebaseAuth.instance.currentUser;
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    _loadUserInfo();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    try {
      final row = await _userInfoService.fetchCurrentUserInfo();
      if (!mounted) return;
      setState(() {
        final rawBeatRhyzId = (row['beat_rhyz_id'] ?? '—').toString();
        _beatRhyzId = rawBeatRhyzId == '—'
            ? rawBeatRhyzId
            : _userInfoService.normalizeBeatRhyzId(rawBeatRhyzId);
        _avatarUrl = row['profile_url']?.toString();
        _profileDisplayName = (row['display_name'] ?? '').toString().trim();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {});
    }
  }

  void _copyToClipboard(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label copied!',
          style: GoogleFonts.lexend(color: Colors.white),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _accent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _maskedEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 3) return email;
    return '${email.substring(0, 3)}***${email.substring(at)}';
  }

  String _maskedId(String id) {
    if (id.length <= 4) return id;
    return '${'•' * (id.length - 4)}${id.substring(id.length - 4)}';
  }

  String _getLoginMethod() {
    final providers =
        _firebaseUser?.providerData.map((p) => p.providerId).toList() ?? [];
    if (providers.contains('google.com')) return 'Google';
    if (providers.contains('facebook.com')) return 'Facebook';
    if (providers.contains('password')) return 'Email & Password';
    if (providers.contains('phone')) return 'Phone Number';
    return providers.isNotEmpty ? providers.first : 'Unknown';
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${m[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final user = _firebaseUser;
    final email = user?.email ?? '—';
    final createdAt = user?.metadata.creationTime;
    final lastSignIn = user?.metadata.lastSignInTime;
    final isVerified = user?.emailVerified ?? false;
    final loginMethod = _getLoginMethod();
    final isGoogle = loginMethod == 'Google';
    final displayName = _profileDisplayName.isNotEmpty
        ? _profileDisplayName
        : (email != '—' ? email.split('@').first : 'BeatRhyz User');

    return Scaffold(
      backgroundColor: _bg,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: CustomScrollView(
            slivers: [
              // ── AppBar ──
              SliverToBoxAdapter(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        _neuIconBtn(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        Expanded(
                          child: Text(
                            'Account Information',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lexend(
                              color: _dark,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 42),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Avatar card ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: _neuCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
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
                          child: ClipOval(
                            child: _avatarUrl != null && _avatarUrl!.isNotEmpty
                                ? Image.network(
                                    _avatarUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _avatarFallback(),
                                  )
                                : _avatarFallback(),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: GoogleFonts.lexend(
                                  color: _dark,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  _waveBar(8, 0),
                                  const SizedBox(width: 3),
                                  _waveBar(14, 0),
                                  const SizedBox(width: 3),
                                  _waveBar(6, 0),
                                  const SizedBox(width: 3),
                                  _waveBar(12, 0),
                                  const SizedBox(width: 3),
                                  _waveBar(9, 0),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Now Playing Life',
                                    style: GoogleFonts.lexend(
                                      color: _accent.withOpacity(0.8),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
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

              // ── Body ──
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ACCOUNT DETAILS
                    _sectionLabel('ACCOUNT DETAILS'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(
                        children: [
                          // Email
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                _iconBadge(Icons.alternate_email_rounded),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Email Address',
                                        style: GoogleFonts.lexend(
                                          color: _muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        email == '—'
                                            ? '—'
                                            : (_isEmailVisible
                                                  ? email
                                                  : _maskedEmail(email)),
                                        style: GoogleFonts.lexend(
                                          color: _dark,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _isEmailVisible = !_isEmailVisible,
                                  ),
                                  child: Icon(
                                    _isEmailVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: _muted,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  onTap: email != '—'
                                      ? () => _copyToClipboard(email, 'Email')
                                      : null,
                                  child: Icon(
                                    Icons.copy_rounded,
                                    color: _accent,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _divider(),
                          // Email status
                          _infoRow(
                            icon: isVerified
                                ? Icons.verified_rounded
                                : Icons.info_outline_rounded,
                            label: 'Email Status',
                            value: isVerified ? 'Verified' : 'Not Verified',
                            valueColor: isVerified
                                ? const Color(0xFF2E9E75)
                                : const Color(0xFFE05C5C),
                          ),
                          _divider(),
                          // BeatRhyz ID
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                _iconBadge(Icons.music_note_rounded),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'BeatRhyz ID',
                                        style: GoogleFonts.lexend(
                                          color: _muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _beatRhyzId == '—'
                                            ? '—'
                                            : (_isBeatRhyzIdVisible
                                                  ? _beatRhyzId
                                                  : _maskedId(_beatRhyzId)),
                                        style: GoogleFonts.sourceCodePro(
                                          color: _dark,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.5,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _isBeatRhyzIdVisible =
                                        !_isBeatRhyzIdVisible,
                                  ),
                                  child: Icon(
                                    _isBeatRhyzIdVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: _muted,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  onTap: _beatRhyzId != '—'
                                      ? () => _copyToClipboard(
                                          _beatRhyzId,
                                          'BeatRhyz ID',
                                        )
                                      : null,
                                  child: Icon(
                                    Icons.copy_rounded,
                                    color: _accent,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // SIGNED IN VIA
                    _sectionLabel('SIGNED IN VIA'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            isGoogle
                                ? ClipOval(
                                    child: Image.network(
                                      'https://developers.google.com/identity/images/g-logo.png',
                                      width: 30,
                                      height: 30,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => _iconBadge(
                                        Icons.g_mobiledata_rounded,
                                      ),
                                    ),
                                  )
                                : _iconBadge(
                                    loginMethod == 'Facebook'
                                        ? Icons.facebook_rounded
                                        : loginMethod == 'Phone Number'
                                        ? Icons.phone_iphone_outlined
                                        : Icons.email_outlined,
                                  ),
                            const SizedBox(width: 14),
                            Text(
                              loginMethod,
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ACTIVITY
                    _sectionLabel('ACTIVITY'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(
                        children: [
                          _infoRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Account Created',
                            value: _formatDate(createdAt),
                          ),
                          _divider(),
                          _infoRow(
                            icon: Icons.login_rounded,
                            label: 'Last Sign In',
                            value: _formatDate(lastSignIn),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // APP
                    _sectionLabel('APP'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(
                        children: [
                          _infoRow(
                            icon: Icons.music_note_rounded,
                            label: 'App Name',
                            value: 'BeatRhyz',
                          ),
                          _divider(),
                          _infoRow(
                            icon: Icons.tag_rounded,
                            label: 'Version',
                            value: 'v1.0.0',
                          ),
                          _divider(),
                          _infoRow(
                            icon: Icons.phone_android_outlined,
                            label: 'Platform',
                            value: 'Android',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    Center(
                      child: Text(
                        '🎵  BeatRhyz — Where Music Meets Your Vibe',
                        style: GoogleFonts.lexend(
                          color: _muted.withOpacity(0.5),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──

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

  Widget _neuCard({required Widget child, EdgeInsets? padding}) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(14),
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

  Widget _iconBadge(IconData icon) => Container(
    width: 45,
    height: 45,
    decoration: BoxDecoration(
      color: _accent.withOpacity(0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: _accent, size: 15),
  );

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      children: [
        _iconBadge(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.lexend(color: _muted, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.lexend(
                  color: valueColor ?? _dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _sectionLabel(String title) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 2),
    child: Text(
      title,
      style: GoogleFonts.lexend(
        color: _accent,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
      ),
    ),
  );

  Widget _divider() => Divider(
    color: const Color(0xFFD0D0DA),
    height: 1,
    thickness: 0.7,
    indent: 16,
    endIndent: 16,
  );

  Widget _avatarFallback() => Container(
    color: _surface,
    child: Icon(Icons.person_rounded, color: _muted, size: 32),
  );

  Widget _waveBar(double h, int delay) => Container(
    width: 3,
    height: h,
    decoration: BoxDecoration(
      color: _accent.withOpacity(0.7),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
