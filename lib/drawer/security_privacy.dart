import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecurityPrivacyPage extends StatefulWidget {
  const SecurityPrivacyPage({super.key});

  @override
  State<SecurityPrivacyPage> createState() => _SecurityPrivacyPageState();
}

class _SecurityPrivacyPageState extends State<SecurityPrivacyPage>
    with SingleTickerProviderStateMixin {

  // ── Palette ──
  static const Color _bg      = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark    = Color(0xFF2C2C3E);
  static const Color _muted   = Color(0xFF9898A8);
  static const Color _accent  = Color(0xFF6060A0);
  static const Color _danger  = Color(0xFFE05C5C);
  static const Color _success = Color(0xFF2E9E75);

  // ── Prefs keys ──
  static const _kTwoFactor       = 'sec_two_factor';
  static const _kLoginAlerts     = 'sec_login_alerts';
  static const _kBiometric       = 'sec_biometric';
  static const _kScreenshot      = 'sec_screenshot';
  static const _kDataCollection  = 'sec_data_collection';
  static const _kPersonalizedAds = 'sec_personalized_ads';
  static const _kActivityVisible = 'sec_activity_visible';
  static const _kSearchVisible   = 'sec_search_visible';

  late AnimationController _animController;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  final _auth = FirebaseAuth.instance;
  User? get _user => _auth.currentUser;

  bool get _isEmailUser {
    final providers =
        _user?.providerData.map((p) => p.providerId).toList() ?? [];
    return providers.contains('password');
  }

  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl     = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _showCurrentPass  = false;
  bool _showNewPass      = false;
  bool _showConfirmPass  = false;
  bool _isChangingPass   = false;
  int  _passStrength     = 0;

  bool _twoFactor       = false;
  bool _loginAlerts     = true;
  bool _biometric       = false;
  bool _screenshot      = false;
  bool _dataCollection  = true;
  bool _personalizedAds = false;
  bool _activityVisible = true;
  bool _searchVisible   = true;
  bool _isLoading       = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim  = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _newPassCtrl.addListener(_updatePasswordStrength);
    _loadPreferences();
  }

  @override
  void dispose() {
    _animController.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _twoFactor       = prefs.getBool(_kTwoFactor)       ?? false;
      _loginAlerts     = prefs.getBool(_kLoginAlerts)     ?? true;
      _biometric       = prefs.getBool(_kBiometric)       ?? false;
      _screenshot      = prefs.getBool(_kScreenshot)      ?? false;
      _dataCollection  = prefs.getBool(_kDataCollection)  ?? true;
      _personalizedAds = prefs.getBool(_kPersonalizedAds) ?? false;
      _activityVisible = prefs.getBool(_kActivityVisible) ?? true;
      _searchVisible   = prefs.getBool(_kSearchVisible)   ?? true;
      _isLoading       = false;
    });
    _animController.forward();
  }

  Future<void> _save(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  void _toggle(String key, bool current, void Function(bool) setter) {
    final v = !current;
    setState(() => setter(v));
    _save(key, v);
  }

  void _updatePasswordStrength() {
    final pass = _newPassCtrl.text;
    if (pass.isEmpty) { setState(() => _passStrength = 0); return; }
    int score = 0;
    if (pass.length >= 8)                                        score++;
    if (RegExp(r'[A-Z]').hasMatch(pass))                         score++;
    if (RegExp(r'[0-9]').hasMatch(pass))                         score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pass))       score++;
    setState(() => _passStrength = score < 2 ? 1 : score < 4 ? 2 : 3);
  }

  String get _strengthLabel =>
      ['', 'Weak', 'Fair', 'Strong'][_passStrength];

  Color get _strengthColor => [
        const Color(0xFFD0D0DA),
        _danger,
        const Color(0xFFFFB347),
        _success,
      ][_passStrength];

  Future<void> _changePassword() async {
    if (_isChangingPass) return;
    final current = _currentPassCtrl.text.trim();
    final newPass = _newPassCtrl.text.trim();
    final confirm = _confirmPassCtrl.text.trim();
    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      _showSnack('Please fill all password fields.', isError: true); return;
    }
    if (newPass != confirm) {
      _showSnack('New passwords do not match.', isError: true); return;
    }
    if (newPass.length < 6) {
      _showSnack('Password must be at least 6 characters.', isError: true); return;
    }
    if (current == newPass) {
      _showSnack('New password must differ from current.', isError: true); return;
    }
    setState(() => _isChangingPass = true);
    try {
      final credential = EmailAuthProvider.credential(
          email: _user?.email ?? '', password: current);
      await _user?.reauthenticateWithCredential(credential);
      await _user?.updatePassword(newPass);
      if (!mounted) return;
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      setState(() => _passStrength = 0);
      _showSnack('Password changed successfully!', isError: false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showSnack(
        e.code == 'wrong-password'
            ? 'Current password is incorrect.'
            : e.code == 'weak-password'
                ? 'New password is too weak.'
                : e.message ?? 'Password change failed.',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      _showSnack('Something went wrong. Try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isChangingPass = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg, style: GoogleFonts.lexend(fontSize: 13)),
      backgroundColor: isError ? _danger : _success,
      behavior       : SnackBarBehavior.floating,
      duration       : const Duration(seconds: 3),
    ));
  }

  void _confirmAction({
    required String title,
    required String message,
    String confirmLabel  = 'Confirm',
    bool isDestructive   = false,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title,
            style: GoogleFonts.lexend(
                color: _dark, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(message,
            style: GoogleFonts.lexend(color: _muted, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: GoogleFonts.lexend(color: _muted)),
          ),
          TextButton(
            onPressed: () { Navigator.of(context).pop(); onConfirm(); },
            child: Text(confirmLabel,
                style: GoogleFonts.lexend(
                  color     : isDestructive ? _danger : _accent,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _accent))
          : FadeTransition(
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
                          child: Row(children: [
                            _neuIconBtn(
                              icon : Icons.arrow_back_ios_new_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            Expanded(
                              child: Text(
                                'Security & Privacy',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lexend(
                                  color        : _dark,
                                  fontSize     : 17,
                                  fontWeight   : FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 42),
                          ]),
                        ),
                      ),
                    ),

                    // ── Protected strip ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: _neuCard(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            child: Row(children: [
                              Container(
                                width : 8, height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: _success,
                                  boxShadow: [BoxShadow(
                                      color: _success.withOpacity(0.4),
                                      blurRadius: 6, spreadRadius: 1)],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text('Your account is protected',
                                  style: GoogleFonts.lexend(
                                      color: _success,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500)),
                              const Spacer(),
                              Icon(Icons.shield_outlined,
                                  color: _success, size: 16),
                            ]),
                          ),
                        ),
                      ),
                    ),

                    // ── Body ──
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([

                          // ── Change Password ──
                          _sectionHeader('Change Password'),
                          const SizedBox(height: 10),
                          _isEmailUser
                              ? _neuCard(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _passField(
                                          controller      : _currentPassCtrl,
                                          label           : 'Current Password',
                                          hint            : 'Enter current password',
                                          icon            : Icons.lock_outline_rounded,
                                          visible         : _showCurrentPass,
                                          onToggleVisible : () => setState(() =>
                                              _showCurrentPass = !_showCurrentPass),
                                        ),
                                        const SizedBox(height: 12),
                                        _passField(
                                          controller      : _newPassCtrl,
                                          label           : 'New Password',
                                          hint            : 'Enter new password',
                                          icon            : Icons.lock_reset_rounded,
                                          visible         : _showNewPass,
                                          onToggleVisible : () => setState(() =>
                                              _showNewPass = !_showNewPass),
                                        ),
                                        if (_passStrength > 0) ...[
                                          const SizedBox(height: 8),
                                          Row(children: [
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(4),
                                                child: LinearProgressIndicator(
                                                  value          : _passStrength / 3,
                                                  backgroundColor: const Color(0xFFD0D0DA),
                                                  valueColor     : AlwaysStoppedAnimation(_strengthColor),
                                                  minHeight      : 4,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(_strengthLabel,
                                                style: GoogleFonts.lexend(
                                                    color     : _strengthColor,
                                                    fontSize  : 11,
                                                    fontWeight: FontWeight.w600)),
                                          ]),
                                        ],
                                        const SizedBox(height: 12),
                                        _passField(
                                          controller      : _confirmPassCtrl,
                                          label           : 'Confirm New Password',
                                          hint            : 'Re-enter new password',
                                          icon            : Icons.lock_rounded,
                                          visible         : _showConfirmPass,
                                          onToggleVisible : () => setState(() =>
                                              _showConfirmPass = !_showConfirmPass),
                                        ),
                                        const SizedBox(height: 14),
                                        // Rule hints
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color       : _accent.withOpacity(0.06),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Column(children: [
                                            _ruleHint('At least 8 characters'),
                                            _ruleHint('One uppercase letter (A-Z)'),
                                            _ruleHint('One number (0-9)'),
                                            _ruleHint('One special character (!@#\$)'),
                                          ]),
                                        ),
                                        const SizedBox(height: 14),
                                        // Update button
                                        GestureDetector(
                                          onTap: _isChangingPass ? null : _changePassword,
                                          child: Container(
                                            height    : 50,
                                            decoration: BoxDecoration(
                                              color       : const Color(0xFF1C1C2E),
                                              borderRadius: BorderRadius.circular(14),
                                              boxShadow   : [
                                                BoxShadow(
                                                  color     : Colors.white.withOpacity(0.15),
                                                  blurRadius: 8,
                                                  offset    : const Offset(-3, -3),
                                                ),
                                                BoxShadow(
                                                  color     : Colors.black.withOpacity(0.35),
                                                  blurRadius: 14,
                                                  offset    : const Offset(4, 6),
                                                ),
                                              ],
                                            ),
                                            child: Center(
                                              child: _isChangingPass
                                                  ? const SizedBox(width: 20, height: 20,
                                                      child: CircularProgressIndicator(
                                                          strokeWidth: 2, color: Colors.white))
                                                  : Text('Update Password',
                                                      style: GoogleFonts.lexend(
                                                        color     : Colors.white,
                                                        fontSize  : 15,
                                                        fontWeight: FontWeight.w600,
                                                      )),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : _neuCard(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(children: [
                                      _iconBadge(Icons.info_outline_rounded),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Password not available',
                                                style: GoogleFonts.lexend(
                                                    color     : _dark,
                                                    fontSize  : 14,
                                                    fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 3),
                                            Text(
                                              'You signed in with Google. Password change is managed by your Google account.',
                                              style: GoogleFonts.lexend(
                                                  color: _muted, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ]),
                                  ),
                                ),

                          const SizedBox(height: 22),

                          // ── Account Security ──
                          _sectionHeader( 'Account Security'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Column(children: [
                              _secToggle(
                                icon    : Icons.phonelink_lock_rounded,
                                title   : 'Two-Factor Authentication',
                                subtitle: 'Extra layer of login protection',
                                value   : _twoFactor,
                                badge   : _twoFactor ? 'ON' : null,
                                onToggle: () => _toggle(_kTwoFactor, _twoFactor, (v) => _twoFactor = v),
                              ),
                              _divider(),
                              _secToggle(
                                icon    : Icons.notifications_active_outlined,
                                title   : 'Login Alerts',
                                subtitle: 'Notify on new device sign-ins',
                                value   : _loginAlerts,
                                onToggle: () => _toggle(_kLoginAlerts, _loginAlerts, (v) => _loginAlerts = v),
                              ),
                              _divider(),
                              _secToggle(
                                icon    : Icons.fingerprint_rounded,
                                title   : 'Biometric Lock',
                                subtitle: 'Use fingerprint or face to unlock',
                                value   : _biometric,
                                onToggle: () => _toggle(_kBiometric, _biometric, (v) => _biometric = v),
                              ),
                              _divider(),
                              _secToggle(
                                icon    : Icons.screenshot_monitor_outlined,
                                title   : 'Block Screenshots',
                                subtitle: 'Prevent screen capture in app',
                                value   : _screenshot,
                                onToggle: () => _toggle(_kScreenshot, _screenshot, (v) => _screenshot = v),
                              ),
                            ]),
                          ),

                          const SizedBox(height: 22),

                          // ── Data & Privacy ──
                          _sectionHeader( 'Data & Privacy'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Column(children: [
                              _secToggle(
                                icon    : Icons.analytics_outlined,
                                title   : 'Usage Data Collection',
                                subtitle: 'Help improve BeatRhyz experience',
                                value   : _dataCollection,
                                onToggle: () => _toggle(_kDataCollection, _dataCollection, (v) => _dataCollection = v),
                              ),
                              _divider(),
                              _secToggle(
                                icon    : Icons.ads_click_rounded,
                                title   : 'Personalized Recommendations',
                                subtitle: 'Based on your listening habits',
                                value   : _personalizedAds,
                                onToggle: () => _toggle(_kPersonalizedAds, _personalizedAds, (v) => _personalizedAds = v),
                              ),
                            ]),
                          ),

                          const SizedBox(height: 22),

                          // ── Visibility ──
                          _sectionHeader( 'Visibility'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Column(children: [
                              _secToggle(
                                icon    : Icons.access_time_rounded,
                                title   : 'Activity Status',
                                subtitle: 'Show when you\'re active in app',
                                value   : _activityVisible,
                                onToggle: () => _toggle(_kActivityVisible, _activityVisible, (v) => _activityVisible = v),
                              ),
                              _divider(),
                              _secToggle(
                                icon    : Icons.search_rounded,
                                title   : 'Appear in Search',
                                subtitle: 'Let others find you by name or ID',
                                value   : _searchVisible,
                                onToggle: () => _toggle(_kSearchVisible, _searchVisible, (v) => _searchVisible = v),
                              ),
                            ]),
                          ),

                          const SizedBox(height: 22),

                          // ── Danger Zone ──
                          _sectionHeader( 'Danger Zone'),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color       : _surface,
                              borderRadius: BorderRadius.circular(14),
                              border      : Border.all(
                                  color: _danger.withOpacity(0.30), width: 1),
                              boxShadow   : [
                                BoxShadow(
                                  color     : Colors.white.withOpacity(0.90),
                                  blurRadius: 12,
                                  offset    : const Offset(-4, -4),
                                ),
                                BoxShadow(
                                  color     : _danger.withOpacity(0.15),
                                  blurRadius: 12,
                                  offset    : const Offset(4, 4),
                                ),
                              ],
                            ),
                            child: Column(children: [
                              _dangerRow(
                                icon    : Icons.logout_rounded,
                                title   : 'Sign Out All Devices',
                                subtitle: 'Log out from all active sessions',
                                isDestructive: false,
                                onTap   : () => _confirmAction(
                                  title       : 'Sign Out All Devices?',
                                  message     : 'You will be logged out from all devices.',
                                  onConfirm   : () => _showSnack(
                                      'Signed out from all devices.', isError: false),
                                ),
                              ),
                              Divider(
                                  color    : _danger.withOpacity(0.15),
                                  height   : 1,
                                  thickness: 0.7,
                                  indent   : 14,
                                  endIndent: 14),
                              _dangerRow(
                                icon    : Icons.delete_outline_rounded,
                                title   : 'Delete Account',
                                subtitle: 'Permanently remove your BeatRhyz account',
                                isDestructive: true,
                                onTap   : () => _confirmAction(
                                  title          : 'Delete Account?',
                                  message        : 'This action cannot be undone. All your data will be permanently deleted.',
                                  confirmLabel   : 'Delete',
                                  isDestructive  : true,
                                  onConfirm      : () => _showSnack(
                                      'Account deletion requested.', isError: false),
                                ),
                              ),
                            ]),
                          ),

                          const SizedBox(height: 30),
                          Center(
                            child: Text(
                              '🎵  BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                  color: _muted.withOpacity(0.5), fontSize: 12),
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

  // ── Widget helpers ──

  Widget _neuIconBtn({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width : 42, height: 42,
          decoration: BoxDecoration(
            color       : _surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow   : [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                  blurRadius: 8, offset: const Offset(3, 3)),
            ],
          ),
          child: Icon(icon, color: _dark, size: 18),
        ),
      );

  Widget _neuCard({required Widget child}) => Container(
        width      : double.infinity,
        decoration : BoxDecoration(
          color       : _surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 12, offset: const Offset(-4, -4)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                blurRadius: 12, offset: const Offset(4, 4)),
          ],
        ),
        child: child,
      );

  Widget _iconBadge(IconData icon) => Container(
        width : 36, height: 36,
        decoration: BoxDecoration(
          color       : _accent.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _accent, size: 16),
      );

  Widget _sectionHeader( String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 2),
        child: Row(children: [
          
          Text(title.toUpperCase(),
              style: GoogleFonts.lexend(
                color        : _accent,
                fontSize     : 13,
                fontWeight   : FontWeight.w700,
                letterSpacing: 1.8,
              )),
        ]),
      );

  Widget _secToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback onToggle,
    String? badge,
  }) =>
      InkWell(
        onTap        : onToggle,
        borderRadius : BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width : 36, height: 36,
              decoration: BoxDecoration(
                color       : value
                    ? _accent.withOpacity(0.18)
                    : _accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  color: value ? _accent : _accent.withOpacity(0.40), size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(title,
                          maxLines : 2,
                          overflow : TextOverflow.ellipsis,
                          style    : GoogleFonts.lexend(
                              color     : _dark,
                              fontSize  : 14,
                              fontWeight: FontWeight.w600)),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color       : _success.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(badge,
                            style: GoogleFonts.lexend(
                                color     : _success,
                                fontSize  : 10,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(color: _muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _NeuSwitch(value: value, onToggle: onToggle, accent: _accent),
          ]),
        ),
      );

  Widget _dangerRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? _danger : _accent;
    return InkWell(
      onTap        : onTap,
      borderRadius : BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width : 36, height: 36,
            decoration: BoxDecoration(
              color       : color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.lexend(
                        color: color, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.lexend(color: _muted, fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: color, size: 18),
        ]),
      ),
    );
  }

  Widget _passField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool visible,
    required VoidCallback onToggleVisible,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.lexend(
                  color: _muted, fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color       : _bg,
              borderRadius: BorderRadius.circular(12),
              boxShadow   : [
                BoxShadow(color: Colors.white.withOpacity(0.90),
                    blurRadius: 6, offset: const Offset(-2, -2)),
                BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                    blurRadius: 6, offset: const Offset(2, 2)),
              ],
            ),
            child: TextField(
              controller : controller,
              obscureText: !visible,
              style: GoogleFonts.lexend(color: _dark, fontSize: 14),
              decoration: InputDecoration(
                prefixIcon: Icon(icon, color: _accent, size: 18),
                suffixIcon: GestureDetector(
                  onTap: onToggleVisible,
                  child: Icon(
                    visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: _muted, size: 18,
                  ),
                ),
                hintText : hint,
                hintStyle: GoogleFonts.lexend(
                    color: _muted.withOpacity(0.5), fontSize: 13),
                border          : InputBorder.none,
                contentPadding  : const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      );

  Widget _ruleHint(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Icon(Icons.circle, color: _accent, size: 5),
          const SizedBox(width: 7),
          Text(text,
              style: GoogleFonts.lexend(color: _muted, fontSize: 11)),
        ]),
      );

  Widget _divider() => Divider(
        color    : const Color(0xFFD0D0DA),
        height   : 1,
        thickness: 0.7,
        indent   : 14,
        endIndent: 14,
      );
}

// ── Neumorphic toggle switch ──
class _NeuSwitch extends StatelessWidget {
  const _NeuSwitch({
    required this.value,
    required this.onToggle,
    required this.accent,
  });
  final bool         value;
  final VoidCallback onToggle;
  final Color        accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 46, height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color       : value ? accent.withOpacity(0.85) : const Color(0xFFD0D0DA),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.80),
                blurRadius: 4, offset: const Offset(-2, -2)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                blurRadius: 4, offset: const Offset(2, 2)),
            if (value)
              BoxShadow(color: accent.withOpacity(0.30),
                  blurRadius: 8, spreadRadius: 1),
          ],
        ),
        child: AnimatedAlign(
          duration : const Duration(milliseconds: 220),
          curve    : Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width : 20, height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape    : BoxShape.circle,
              color    : Colors.white,
              boxShadow: [BoxShadow(
                  color: Colors.black.withOpacity(0.15), blurRadius: 4)],
            ),
          ),
        ),
      ),
    );
  }
}