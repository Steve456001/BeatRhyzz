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
  // ── Colors ──
  static const _bgColor = Color(0xFF0B0E14);
  static const _headerColor = Color(0xFF0D1018);
  static const _cardColor = Color(0xFF11141D);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dividerColor = Color(0xFF1E2330);
  static const _dangerColor = Color(0xFFFF6B6B);
  static const _successColor = Color(0xFF4ECBA7);
  static const _inputColor = Color(0xFF181D28);

  // ── Prefs keys ──
  static const _kTwoFactor = 'sec_two_factor';
  static const _kLoginAlerts = 'sec_login_alerts';
  static const _kBiometric = 'sec_biometric';
  static const _kScreenshot = 'sec_screenshot';
  static const _kDataCollection = 'sec_data_collection';
  static const _kPersonalizedAds = 'sec_personalized_ads';
  static const _kActivityVisible = 'sec_activity_visible';
  static const _kSearchVisible = 'sec_search_visible';

  // ── Animation ──
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── Firebase ──
  final _auth = FirebaseAuth.instance;
  User? get _user => _auth.currentUser;

  // Check if user signed up with email/password.
  bool get _isEmailUser {
    final providers =
        _user?.providerData.map((p) => p.providerId).toList() ?? [];
    final result = providers.contains('password');
    debugPrint(
      '🔍 [SecurityPrivacy] _isEmailUser=$result | providers=$providers',
    );
    return result;
  }

  // ── Password controllers ──
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _showCurrentPass = false;
  bool _showNewPass = false;
  bool _showConfirmPass = false;
  bool _isChangingPass = false;

  // ── Password strength ──
  // 0 = empty, 1 = weak, 2 = fair, 3 = strong
  int _passStrength = 0;

  // ── Privacy toggles ──
  bool _twoFactor = false;
  bool _loginAlerts = true;
  bool _biometric = false;
  bool _screenshot = false;
  bool _dataCollection = true;
  bool _personalizedAds = false;
  bool _activityVisible = true;
  bool _searchVisible = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint('🚀 [SecurityPrivacy] Page initialized');
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _newPassCtrl.addListener(_updatePasswordStrength);
    debugPrint('🎬 [SecurityPrivacy] Animation controller created');
    debugPrint('👂 [SecurityPrivacy] Password strength listener attached');
    _loadPreferences();
  }

  @override
  void dispose() {
    debugPrint('🗑️ [SecurityPrivacy] Disposing page resources');
    _animController.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    debugPrint('✅ [SecurityPrivacy] All controllers disposed');
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    debugPrint(
      '📦 [SecurityPrivacy] Loading preferences from SharedPreferences...',
    );
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      debugPrint(
        '⚠️ [SecurityPrivacy] Widget unmounted before prefs loaded',
      );
      return;
    }
    setState(() {
      _twoFactor = prefs.getBool(_kTwoFactor) ?? false;
      _loginAlerts = prefs.getBool(_kLoginAlerts) ?? true;
      _biometric = prefs.getBool(_kBiometric) ?? false;
      _screenshot = prefs.getBool(_kScreenshot) ?? false;
      _dataCollection = prefs.getBool(_kDataCollection) ?? true;
      _personalizedAds = prefs.getBool(_kPersonalizedAds) ?? false;
      _activityVisible = prefs.getBool(_kActivityVisible) ?? true;
      _searchVisible = prefs.getBool(_kSearchVisible) ?? true;
      _isLoading = false;
    });
    debugPrint('✅ [SecurityPrivacy] Preferences loaded successfully:');
    debugPrint('   🔐 twoFactor=$_twoFactor');
    debugPrint('   🔔 loginAlerts=$_loginAlerts');
    debugPrint('   👆 biometric=$_biometric');
    debugPrint('   📸 screenshot=$_screenshot');
    debugPrint('   📊 dataCollection=$_dataCollection');
    debugPrint('   🎯 personalizedAds=$_personalizedAds');
    debugPrint('   👁️  activityVisible=$_activityVisible');
    debugPrint('   🔎 searchVisible=$_searchVisible');
    _animController.forward();
    debugPrint('🎬 [SecurityPrivacy] Page animation started');
  }

  Future<void> _save(String key, bool value) async {
    debugPrint(
      '💾 [SecurityPrivacy] Saving pref → key=$key value=$value',
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
    debugPrint('✅ [SecurityPrivacy] Pref saved → key=$key');
  }

  void _toggle(String key, bool current, void Function(bool) setter) {
    final newVal = !current;
    debugPrint(
      '🔄 [SecurityPrivacy] Toggle → key=$key | $current → $newVal',
    );
    setState(() => setter(newVal));
    _save(key, newVal);
  }

  // Evaluate password strength.
  void _updatePasswordStrength() {
    final pass = _newPassCtrl.text;
    if (pass.isEmpty) {
      setState(() => _passStrength = 0);
      debugPrint(
        '🔑 [SecurityPrivacy] Password cleared → strength reset to 0',
      );
      return;
    }
    int score = 0;
    if (pass.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(pass)) score++;
    if (RegExp(r'[0-9]').hasMatch(pass)) score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(pass)) score++;
    final prev = _passStrength;
    setState(() => _passStrength = score < 2 ? 1 : score < 4 ? 2 : 3);
    if (prev != _passStrength) {
      debugPrint(
        '💪 [SecurityPrivacy] Password strength: $prev → $_passStrength ($_strengthLabel)',
      );
    }
  }

  String get _strengthLabel {
    switch (_passStrength) {
      case 1:
        return 'Weak';
      case 2:
        return 'Fair';
      case 3:
        return 'Strong';
      default:
        return '';
    }
  }

  Color get _strengthColor {
    switch (_passStrength) {
      case 1:
        return _dangerColor;
      case 2:
        return const Color(0xFFFFB347);
      case 3:
        return _successColor;
      default:
        return _dividerColor;
    }
  }

  // Change password via Firebase re-auth + updatePassword.
  Future<void> _changePassword() async {
    debugPrint('🔑 [SecurityPrivacy] Change password button tapped');
    if (_isChangingPass) {
      debugPrint(
        '⚠️ [SecurityPrivacy] Already changing password, ignoring tap',
      );
      return;
    }

    final current = _currentPassCtrl.text.trim();
    final newPass = _newPassCtrl.text.trim();
    final confirm = _confirmPassCtrl.text.trim();

    debugPrint(
      '📝 [SecurityPrivacy] Fields → current:${current.isNotEmpty ? "filled" : "empty"} | new:${newPass.isNotEmpty ? "filled" : "empty"} | confirm:${confirm.isNotEmpty ? "filled" : "empty"}',
    );

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      debugPrint('❌ [SecurityPrivacy] Validation failed: empty fields');
      _showSnack('Please fill all password fields.', isError: true);
      return;
    }
    if (newPass != confirm) {
      debugPrint(
        '❌ [SecurityPrivacy] Validation failed: passwords do not match',
      );
      _showSnack('New passwords do not match.', isError: true);
      return;
    }
    if (newPass.length < 6) {
      debugPrint(
        '❌ [SecurityPrivacy] Validation failed: password too short (${newPass.length} chars)',
      );
      _showSnack('Password must be at least 6 characters.', isError: true);
      return;
    }
    if (current == newPass) {
      debugPrint(
        '❌ [SecurityPrivacy] Validation failed: new password same as current',
      );
      _showSnack('New password must be different from current.', isError: true);
      return;
    }

    debugPrint(
      '✅ [SecurityPrivacy] All validations passed — starting password change',
    );
    setState(() => _isChangingPass = true);

    try {
      debugPrint(
        '🔐 [SecurityPrivacy] Re-authenticating user: ${_user?.email}',
      );
      final credential = EmailAuthProvider.credential(
        email: _user?.email ?? '',
        password: current,
      );
      await _user?.reauthenticateWithCredential(credential);
      debugPrint('✅ [SecurityPrivacy] Re-authentication successful');

      debugPrint('🔄 [SecurityPrivacy] Calling Firebase updatePassword...');
      await _user?.updatePassword(newPass);
      debugPrint('✅ [SecurityPrivacy] Firebase password updated successfully');

      if (!mounted) {
        debugPrint(
          '⚠️ [SecurityPrivacy] Widget unmounted after password update',
        );
        return;
      }
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      setState(() => _passStrength = 0);
      debugPrint('🧹 [SecurityPrivacy] Password fields cleared after success');
      _showSnack('Password changed successfully!', isError: false);
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '❌ [SecurityPrivacy] FirebaseAuthException → code=${e.code} | message=${e.message}',
      );
      if (!mounted) return;
      final msg = e.code == 'wrong-password'
          ? 'Current password is incorrect.'
          : e.code == 'weak-password'
              ? 'New password is too weak.'
              : e.message ?? 'Password change failed.';
      debugPrint('⚠️ [SecurityPrivacy] Error shown to user: $msg');
      _showSnack(msg, isError: true);
    } catch (e) {
      debugPrint(
        '❌ [SecurityPrivacy] Unexpected error during password change: $e',
      );
      if (!mounted) return;
      _showSnack('Something went wrong. Try again.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isChangingPass = false);
        debugPrint('🏁 [SecurityPrivacy] Password change flow complete');
      }
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    debugPrint(
      '📣 [SecurityPrivacy] Snackbar → isError=$isError msg="$msg"',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.lexend(fontSize: 13)),
        backgroundColor: isError ? _dangerColor : _successColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint(
      '🏗️ [SecurityPrivacy] build() called | isLoading=$_isLoading | isEmailUser=$_isEmailUser',
    );
    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _accentColor))
          : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: CustomScrollView(
                  slivers: [

                    // ── Header ──
                    SliverToBoxAdapter(
                      child: Container(
                        padding:
                            const EdgeInsets.fromLTRB(16, 52, 16, 24),
                        decoration: const BoxDecoration(
                          color: _headerColor,
                          borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(28)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    debugPrint(
                                      '🔙 [SecurityPrivacy] Back button tapped',
                                    );
                                    Navigator.of(context).pop();
                                  },
                                  child: const Icon(
                                    Icons.arrow_back,
                                    color: Colors.white,
                                    size: 23,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Security & Privacy',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.lexend(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 36),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: _successColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color:
                                        _successColor.withValues(alpha: 0.2),
                                    width: 0.8),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _successColor,
                                      boxShadow: [
                                        BoxShadow(
                                          color: _successColor.withValues(
                                              alpha: 0.5),
                                          blurRadius: 6,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Your account is protected',
                                    style: GoogleFonts.lexend(
                                      color: _successColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.shield_outlined,
                                      color: _successColor, size: 16),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Body ──
                    SliverPadding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 22, 16, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([

                          // Always show change password section.
                          ...[
                            _SectionHeader(
                                emoji: '🔑', title: 'Change Password'),
                            const SizedBox(height: 8),
                            _isEmailUser
                                ? Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: _dividerColor, width: 0.8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _PassField(
                                          controller: _currentPassCtrl,
                                          label: 'Current Password',
                                          hint: 'Enter current password',
                                          icon: Icons.lock_outline_rounded,
                                          visible: _showCurrentPass,
                                          onToggleVisible: () {
                                            debugPrint(
                                              '👁️  [SecurityPrivacy] Current password visibility → ${!_showCurrentPass}',
                                            );
                                            setState(() => _showCurrentPass =
                                                !_showCurrentPass);
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                        _PassField(
                                          controller: _newPassCtrl,
                                          label: 'New Password',
                                          hint: 'Enter new password',
                                          icon: Icons.lock_reset_rounded,
                                          visible: _showNewPass,
                                          onToggleVisible: () {
                                            debugPrint(
                                              '👁️  [SecurityPrivacy] New password visibility → ${!_showNewPass}',
                                            );
                                            setState(() =>
                                                _showNewPass = !_showNewPass);
                                          },
                                        ),
                                        if (_passStrength > 0) ...[
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  child:
                                                      LinearProgressIndicator(
                                                    value: _passStrength / 3,
                                                    backgroundColor:
                                                        _dividerColor,
                                                    valueColor:
                                                        AlwaysStoppedAnimation(
                                                            _strengthColor),
                                                    minHeight: 4,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                _strengthLabel,
                                                style: GoogleFonts.lexend(
                                                  color: _strengthColor,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        _PassField(
                                          controller: _confirmPassCtrl,
                                          label: 'Confirm New Password',
                                          hint: 'Re-enter new password',
                                          icon: Icons.lock_rounded,
                                          visible: _showConfirmPass,
                                          onToggleVisible: () {
                                            debugPrint(
                                              '👁️  [SecurityPrivacy] Confirm password visibility → ${!_showConfirmPass}',
                                            );
                                            setState(() => _showConfirmPass =
                                                !_showConfirmPass);
                                          },
                                        ),
                                        const SizedBox(height: 16),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: _accentColor.withValues(
                                                alpha: 0.06),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _RuleHint(
                                                  text: 'At least 8 characters'),
                                              _RuleHint(
                                                  text:
                                                      'One uppercase letter (A-Z)'),
                                              _RuleHint(
                                                  text: 'One number (0-9)'),
                                              _RuleHint(
                                                  text:
                                                      'One special character (!@#\$)'),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 46,
                                          child: ElevatedButton(
                                            onPressed: _isChangingPass
                                                ? null
                                                : _changePassword,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _accentColor,
                                              disabledBackgroundColor:
                                                  _accentColor.withValues(
                                                      alpha: 0.4),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              elevation: 0,
                                            ),
                                            child: _isChangingPass
                                                ? const SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                : Text(
                                                    'Update Password',
                                                    style: GoogleFonts.lexend(
                                                      color: Colors.white,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: _dividerColor, width: 0.8),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: _accentColor.withValues(
                                                alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Icon(
                                            Icons.info_outline_rounded,
                                            color: _accentColor,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Password not available',
                                                style: GoogleFonts.lexend(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'You signed in with Google. Password change is managed by your Google account.',
                                                style: GoogleFonts.lexend(
                                                  color: _subtitleColor,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            const SizedBox(height: 22),
                          ],

                          // ── Account Security ──
                          _SectionHeader(
                              emoji: '🛡️', title: 'Account Security'),
                          const SizedBox(height: 8),
                          _SecCard(
                            children: [
                              _SecToggle(
                                icon: Icons.phonelink_lock_rounded,
                                title: 'Two-Factor Authentication',
                                subtitle: 'Extra layer of login protection',
                                value: _twoFactor,
                                badgeLabel: _twoFactor ? 'ON' : null,
                                badgeColor: _successColor,
                                onToggle: () {
                                  debugPrint(
                                    '🔐 [SecurityPrivacy] Two-Factor Authentication → ${!_twoFactor}',
                                  );
                                  _toggle(_kTwoFactor, _twoFactor,
                                      (v) => _twoFactor = v);
                                },
                              ),
                              _divider(),
                              _SecToggle(
                                icon: Icons.notifications_active_outlined,
                                title: 'Login Alerts',
                                subtitle: 'Notify on new device sign-ins',
                                value: _loginAlerts,
                                onToggle: () {
                                  debugPrint(
                                    '🔔 [SecurityPrivacy] Login Alerts → ${!_loginAlerts}',
                                  );
                                  _toggle(_kLoginAlerts, _loginAlerts,
                                      (v) => _loginAlerts = v);
                                },
                              ),
                              _divider(),
                              _SecToggle(
                                icon: Icons.fingerprint_rounded,
                                title: 'Biometric Lock',
                                subtitle: 'Use fingerprint or face to unlock',
                                value: _biometric,
                                onToggle: () {
                                  debugPrint(
                                    '👆 [SecurityPrivacy] Biometric Lock → ${!_biometric}',
                                  );
                                  _toggle(_kBiometric, _biometric,
                                      (v) => _biometric = v);
                                },
                              ),
                              _divider(),
                              _SecToggle(
                                icon: Icons.screenshot_monitor_outlined,
                                title: 'Block Screenshots',
                                subtitle: 'Prevent screen capture in app',
                                value: _screenshot,
                                onToggle: () {
                                  debugPrint(
                                    '📸 [SecurityPrivacy] Block Screenshots → ${!_screenshot}',
                                  );
                                  _toggle(_kScreenshot, _screenshot,
                                      (v) => _screenshot = v);
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Data & Privacy ──
                          _SectionHeader(
                              emoji: '📊', title: 'Data & Privacy'),
                          const SizedBox(height: 8),
                          _SecCard(
                            children: [
                              _SecToggle(
                                icon: Icons.analytics_outlined,
                                title: 'Usage Data Collection',
                                subtitle: 'Help improve BeatRhyz experience',
                                value: _dataCollection,
                                onToggle: () {
                                  debugPrint(
                                    '📊 [SecurityPrivacy] Usage Data Collection → ${!_dataCollection}',
                                  );
                                  _toggle(_kDataCollection, _dataCollection,
                                      (v) => _dataCollection = v);
                                },
                              ),
                              _divider(),
                              _SecToggle(
                                icon: Icons.ads_click_rounded,
                                title: 'Personalized Recommendations',
                                subtitle: 'Based on your listening habits',
                                value: _personalizedAds,
                                onToggle: () {
                                  debugPrint(
                                    '🎯 [SecurityPrivacy] Personalized Recommendations → ${!_personalizedAds}',
                                  );
                                  _toggle(_kPersonalizedAds, _personalizedAds,
                                      (v) => _personalizedAds = v);
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Visibility ──
                          _SectionHeader(
                              emoji: '👁️', title: 'Visibility'),
                          const SizedBox(height: 8),
                          _SecCard(
                            children: [
                              _SecToggle(
                                icon: Icons.access_time_rounded,
                                title: 'Activity Status',
                                subtitle: 'Show when you\'re active in app',
                                value: _activityVisible,
                                onToggle: () {
                                  debugPrint(
                                    '⏱️  [SecurityPrivacy] Activity Status → ${!_activityVisible}',
                                  );
                                  _toggle(_kActivityVisible, _activityVisible,
                                      (v) => _activityVisible = v);
                                },
                              ),
                              _divider(),
                              _SecToggle(
                                icon: Icons.search_rounded,
                                title: 'Appear in Search',
                                subtitle: 'Let others find you by name or ID',
                                value: _searchVisible,
                                onToggle: () {
                                  debugPrint(
                                    '🔎 [SecurityPrivacy] Appear in Search → ${!_searchVisible}',
                                  );
                                  _toggle(_kSearchVisible, _searchVisible,
                                      (v) => _searchVisible = v);
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Danger Zone ──
                          _SectionHeader(
                              emoji: '⚠️', title: 'Danger Zone'),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: _cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: _dangerColor.withValues(alpha: 0.25),
                                  width: 0.8),
                            ),
                            child: Column(
                              children: [
                                _DangerRow(
                                  icon: Icons.logout_rounded,
                                  title: 'Sign Out All Devices',
                                  subtitle:
                                      'Log out from all active sessions',
                                  onTap: () {
                                    debugPrint(
                                      '🚪 [SecurityPrivacy] Sign Out All Devices tapped',
                                    );
                                    _confirmAction(
                                      title: 'Sign Out All Devices?',
                                      message:
                                          'You will be logged out from all devices.',
                                      onConfirm: () {
                                        debugPrint(
                                          '✅ [SecurityPrivacy] Sign out all devices confirmed',
                                        );
                                        _showSnack(
                                            'Signed out from all devices.',
                                            isError: false);
                                      },
                                    );
                                  },
                                ),
                                Divider(
                                  color: _dangerColor.withValues(alpha: 0.15),
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                                _DangerRow(
                                  icon: Icons.delete_outline_rounded,
                                  title: 'Delete Account',
                                  subtitle:
                                      'Permanently remove your BeatRhyz account',
                                  isDestructive: true,
                                  onTap: () {
                                    debugPrint(
                                      '🗑️  [SecurityPrivacy] Delete Account tapped',
                                    );
                                    _confirmAction(
                                      title: 'Delete Account?',
                                      message:
                                          'This action cannot be undone. All your data will be permanently deleted.',
                                      confirmLabel: 'Delete',
                                      isDestructive: true,
                                      onConfirm: () {
                                        debugPrint(
                                          '⚠️ [SecurityPrivacy] Delete account confirmed by user',
                                        );
                                        _showSnack(
                                            'Account deletion requested.',
                                            isError: false);
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 30),

                          Center(
                            child: Text(
                              '🎵 BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                color:
                                    _subtitleColor.withValues(alpha: 0.4),
                                fontSize: 11,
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

  void _confirmAction({
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    bool isDestructive = false,
    required VoidCallback onConfirm,
  }) {
    debugPrint(
      '💬 [SecurityPrivacy] Confirm dialog → title="$title" isDestructive=$isDestructive',
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: GoogleFonts.lexend(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700),
        ),
        content: Text(
          message,
          style: GoogleFonts.lexend(color: _subtitleColor, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint(
                '↩️  [SecurityPrivacy] Dialog cancelled by user',
              );
              Navigator.of(context).pop();
            },
            child: Text('Cancel',
                style: GoogleFonts.lexend(color: _subtitleColor)),
          ),
          TextButton(
            onPressed: () {
              debugPrint(
                '✅ [SecurityPrivacy] Dialog confirmed → action="$confirmLabel"',
              );
              Navigator.of(context).pop();
              onConfirm();
            },
            child: Text(
              confirmLabel,
              style: GoogleFonts.lexend(
                color: isDestructive ? _dangerColor : _accentColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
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

// ── Password input field ──
class _PassField extends StatelessWidget {
  const _PassField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.visible,
    required this.onToggleVisible,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool visible;
  final VoidCallback onToggleVisible;

  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _inputColor = Color(0xFF181D28);
  static const _dividerColor = Color(0xFF1E2330);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lexend(
              color: _subtitleColor,
              fontSize: 12,
              fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: _inputColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _dividerColor, width: 0.8),
          ),
          child: TextField(
            controller: controller,
            obscureText: !visible,
            style: GoogleFonts.lexend(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: _accentColor, size: 18),
              suffixIcon: GestureDetector(
                onTap: onToggleVisible,
                child: Icon(
                  visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _subtitleColor,
                  size: 18,
                ),
              ),
              hintText: hint,
              hintStyle: GoogleFonts.lexend(
                  color: _subtitleColor.withValues(alpha: 0.5),
                  fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Password rule hint row ──
class _RuleHint extends StatelessWidget {
  const _RuleHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.circle, color: Color(0xFF8FA2FF), size: 5),
          const SizedBox(width: 7),
          Text(
            text,
            style: GoogleFonts.lexend(
                color: const Color(0xFF9DA3AE), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ── Section header with emoji ──
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.emoji, required this.title});
  final String emoji;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 7),
          Text(
            title.toUpperCase(),
            style: GoogleFonts.lexend(
              color: const Color(0xFF8FA2FF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Security card ──
class _SecCard extends StatelessWidget {
  const _SecCard({required this.children});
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

// ── Security toggle row ──
class _SecToggle extends StatelessWidget {
  const _SecToggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onToggle,
    this.badgeLabel,
    this.badgeColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onToggle;
  final String? badgeLabel;
  final Color? badgeColor;

  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: value
                    ? _accentColor.withValues(alpha: 0.18)
                    : _accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  color: value
                      ? _accentColor
                      : _accentColor.withValues(alpha: 0.45),
                  size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                      ),
                      if (badgeLabel != null) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: badgeColor?.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            badgeLabel!,
                            style: GoogleFonts.lexend(
                                color: badgeColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(
                          color: _subtitleColor, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _GlowSwitch(value: value, onToggle: onToggle),
          ],
        ),
      ),
    );
  }
}

// ── Danger zone row ──
class _DangerRow extends StatelessWidget {
  const _DangerRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDestructive;

  static const _dangerColor = Color(0xFFFF6B6B);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? _dangerColor : _accentColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.lexend(
                          color: color,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(
                          color: _subtitleColor, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Custom glow toggle ──
class _GlowSwitch extends StatelessWidget {
  const _GlowSwitch({required this.value, required this.onToggle});
  final bool value;
  final VoidCallback onToggle;

  static const _accentColor = Color(0xFF8FA2FF);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 46,
        height: 26,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: value
              ? _accentColor.withValues(alpha: 0.9)
              : const Color(0xFF2B3140),
          boxShadow: value
              ? [
                  BoxShadow(
                    color: _accentColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment:
              value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}