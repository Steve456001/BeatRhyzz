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
  static const _bgColor = Color(0xFF0B0E14);
  static const _cardColor = Color(0xFF11141D);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dividerColor = Color(0xFF1E2330);

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  User? _firebaseUser;
  bool _isEmailVisible = false;
  bool _isBeatRhyzIdVisible = false;

  String _beatRhyzId = '—';
  String? _avatarUrl;
  bool _isLoading = true;

  final _userInfoService = SupabaseUserInfoService();

  @override
  void initState() {
    super.initState();
    _firebaseUser = FirebaseAuth.instance.currentUser;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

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
        _beatRhyzId = (row['beat_rhyz_id'] ?? '—').toString();
        _avatarUrl = row['profile_url']?.toString();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _copyToClipboard(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _accentColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _maskedEmail(String email) {
    final atIndex = email.indexOf('@');
    if (atIndex <= 3) return email;
    return '${email.substring(0, 3)}***${email.substring(atIndex)}';
  }

  String _maskedBeatRhyzId(String id) {
    if (id.length <= 4) return id;
    return '${'•' * (id.length - 4)}${id.substring(id.length - 4)}';
  }

  String _getLoginMethod() {
    final user = _firebaseUser;
    if (user == null) return 'Unknown';
    final providers = user.providerData.map((p) => p.providerId).toList();
    if (providers.contains('google.com')) return 'Google';
    if (providers.contains('facebook.com')) return 'Facebook';
    if (providers.contains('password')) return 'Email & Password';
    if (providers.contains('phone')) return 'Phone Number';
    return providers.isNotEmpty ? providers.first : 'Unknown';
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final user = _firebaseUser;
    final email = user?.email ?? '—';
    final createdAt = user?.metadata.creationTime;
    final lastSignIn = user?.metadata.lastSignInTime;
    final isEmailVerified = user?.emailVerified ?? false;
    final loginMethod = _getLoginMethod();
    final isGoogle = loginMethod == 'Google';

    return Scaffold(
      backgroundColor: _bgColor,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: CustomScrollView(
            slivers: [

              // ── Top Header ──
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 52, 16, 28),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0D1018),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // ── Top nav row: back left | title center | spacer right ──
                      Row(
                        children: [
                          // Back button — left.
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 36,
                              height: 36,
                             
                              child: const Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                          ),
                          // Title — center (Expanded fills space, textAlign center).
                          Expanded(
                            child: Text(
                              'Account Information',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          // Invisible balance box same width as back button.
                          const SizedBox(width: 36),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // ── Avatar + display name + wave tag ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF1E2330),
                                width: 0.8,
                              ),
                              color: const Color(0xFF0D1018),
                            ),
                            child: ClipOval(
                              child: _avatarUrl != null &&
                                      _avatarUrl!.isNotEmpty
                                  ? Image.network(
                                      _avatarUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.person,
                                              color: Colors.white54,
                                              size: 32),
                                    )
                                  : const Icon(Icons.person,
                                      color: Colors.white54, size: 32),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.displayName?.isNotEmpty == true
                                      ? user!.displayName!
                                      : (email != '—'
                                          ? email.split('@').first
                                          : 'BeatRhyz User'),
                                  style: GoogleFonts.lexend(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _WaveBar(height: 8, delay: 0),
                                    const SizedBox(width: 3),
                                    _WaveBar(height: 14, delay: 100),
                                    const SizedBox(width: 3),
                                    _WaveBar(height: 6, delay: 200),
                                    const SizedBox(width: 3),
                                    _WaveBar(height: 12, delay: 50),
                                    const SizedBox(width: 3),
                                    _WaveBar(height: 9, delay: 150),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Now Playing Life',
                                      style: GoogleFonts.lexend(
                                        color: _accentColor.withValues(
                                            alpha: 0.8),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Body ──
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([

                    _SectionLabel(title: 'ACCOUNT DETAILS'),
                    const SizedBox(height: 8),
                    _InfoCard(
                      children: [
                        // Email.
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 17),
                          child: Row(
                            children: [
                              _iconBadge(Icons.alternate_email_rounded),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('Email Address',
                                        style: GoogleFonts.lexend(
                                            color: _subtitleColor,
                                            fontSize: 13)),
                                    const SizedBox(height: 3),
                                    Text(
                                      email == '—'
                                          ? '—'
                                          : (_isEmailVisible
                                              ? email
                                              : _maskedEmail(email)),
                                      style: GoogleFonts.lexend(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() =>
                                    _isEmailVisible = !_isEmailVisible),
                                child: Icon(
                                  _isEmailVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _subtitleColor,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: email != '—'
                                    ? () =>
                                        _copyToClipboard(email, 'Email')
                                    : null,
                                child: const Icon(Icons.copy_rounded,
                                    color: _accentColor, size: 18),
                              ),
                            ],
                          ),
                        ),
                        _divider(),
                        // Email status.
                        _InfoRow(
                          icon: isEmailVerified
                              ? Icons.verified_rounded
                              : Icons.info_outline_rounded,
                          label: 'Email Status',
                          value: isEmailVerified
                              ? 'Verified'
                              : 'Not Verified',
                          valueColor: isEmailVerified
                              ? const Color(0xFF4ECBA7)
                              : const Color(0xFFFF7A6E),
                        ),
                        _divider(),
                        // BeatRhyz ID.
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
                          child: Row(
                            children: [
                              _iconBadge(Icons.music_note_rounded),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('BeatRhyz ID',
                                        style: GoogleFonts.lexend(
                                            color: _subtitleColor,
                                            fontSize: 13)),
                                    const SizedBox(height: 3),
                                    Text(
                                      _beatRhyzId == '—'
                                          ? '—'
                                          : (_isBeatRhyzIdVisible
                                              ? _beatRhyzId
                                              : _maskedBeatRhyzId(
                                                  _beatRhyzId)),
                                      style: GoogleFonts.sourceCodePro(
                                          color: Colors.white,
                                          fontSize: 14,
                                          letterSpacing: 0.5,
                                          fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() =>
                                    _isBeatRhyzIdVisible =
                                        !_isBeatRhyzIdVisible),
                                child: Icon(
                                  _isBeatRhyzIdVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: _subtitleColor,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: _beatRhyzId != '—'
                                    ? () => _copyToClipboard(
                                        _beatRhyzId, 'BeatRhyz ID')
                                    : null,
                                child: const Icon(Icons.copy_rounded,
                                    color: _accentColor, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── Signed In Via ──
                    _SectionLabel(title: 'SIGNED IN VIA'),
                    const SizedBox(height: 8),
                    _InfoCard(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
                          child: Row(
                            children: [
                              isGoogle
                                  ? ClipOval(
                                      child: Image.network(
                                        'https://developers.google.com/identity/images/g-logo.png',
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.g_mobiledata_rounded,
                                          color: _accentColor,
                                          size: 22,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: _accentColor.withValues(
                                            alpha: 0.12),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        loginMethod == 'Facebook'
                                            ? Icons.facebook_rounded
                                            : loginMethod == 'Phone Number'
                                                ? Icons
                                                    .phone_iphone_outlined
                                                : Icons.email_outlined,
                                        color: _accentColor,
                                        size: 18,
                                      ),
                                    ),
                              const SizedBox(width: 12),
                              Text(
                                loginMethod,
                                style: GoogleFonts.lexend(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── Activity ──
                    _SectionLabel(title: 'ACTIVITY'),
                    const SizedBox(height: 8),
                    _InfoCard(
                      children: [
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Account Created',
                          value: _formatDate(createdAt),
                        ),
                        _divider(),
                        _InfoRow(
                          icon: Icons.login_rounded,
                          label: 'Last Sign In',
                          value: _formatDate(lastSignIn),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── App ──
                    _SectionLabel(title: 'APP'),
                    const SizedBox(height: 8),
                    _InfoCard(
                      children: [
                        _InfoRow(
                          icon: Icons.music_note_rounded,
                          label: 'App Name',
                          value: 'BeatRhyz',
                        ),
                        _divider(),
                        _InfoRow(
                          icon: Icons.tag_rounded,
                          label: 'Version',
                          value: 'v1.0.0',
                        ),
                        _divider(),
                        _InfoRow(
                          icon: Icons.phone_android_outlined,
                          label: 'Platform',
                          value: 'Android',
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    Center(
                      child: Text(
                        '🎵 BeatRhyz — Where Music Meets Your Vibe',
                        style: GoogleFonts.lexend(
                          color: _subtitleColor.withValues(alpha: 0.45),
                          fontSize: 12,
                          letterSpacing: 0.3,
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

  Widget _iconBadge(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: _accentColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: _accentColor, size: 18),
    );
  }

  Widget _divider() => const Divider(
        color: _dividerColor,
        height: 1,
        thickness: 0.7,
        indent: 14,
        endIndent: 14,
      );
}

// ── Section Label ──
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Text(
        title,
        style: GoogleFonts.lexend(
          color: const Color(0xFF8FA2FF),
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.8,
        ),
      ),
    );
  }
}

// ── Info Card ──
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF11141D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2330), width: 0.8),
      ),
      child: Column(children: children),
    );
  }
}

// ── Info Row ──
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onCopy;

  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _accentColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.lexend(
                        color: _subtitleColor, fontSize: 13)),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: GoogleFonts.lexend(
                    color: valueColor ?? Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onCopy != null)
            GestureDetector(
              onTap: onCopy,
              child: const Icon(Icons.copy_rounded,
                  color: _accentColor, size: 18),
            ),
        ],
      ),
    );
  }
}

// ── Sound Wave Bar ──
class _WaveBar extends StatelessWidget {
  const _WaveBar({required this.height, required this.delay});
  final double height;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF8FA2FF).withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}