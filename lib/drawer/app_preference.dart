import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencePage extends StatefulWidget {
  const AppPreferencePage({super.key});

  @override
  State<AppPreferencePage> createState() => _AppPreferencePageState();
}

class _AppPreferencePageState extends State<AppPreferencePage>
    with SingleTickerProviderStateMixin {
  // ── Colors ──
  static const _bgColor = Color(0xFF0B0E14);
  static const _headerColor = Color(0xFF0D1018);
  static const _cardColor = Color(0xFF11141D);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dividerColor = Color(0xFF1E2330);

  // ── Preference keys ──
  static const _kPushNotifications = 'pref_push_notifications';
  static const _kVibeAlerts = 'pref_vibe_alerts';
  static const _kChatSounds = 'pref_chat_sounds';
  static const _kAutoPlay = 'pref_auto_play';
  static const _kHighQuality = 'pref_high_quality';
  static const _kCrossfade = 'pref_crossfade';
  static const _kShowOnline = 'pref_show_online';
  static const _kReadReceipts = 'pref_read_receipts';
  static const _kPublicProfile = 'pref_public_profile';
  static const _kDarkMode = 'pref_dark_mode';
  static const _kCompactMode = 'pref_compact_mode';
  static const _kAnimations = 'pref_animations';

  // ── States ──
  bool _pushNotifications = true;
  bool _vibeAlerts = true;
  bool _chatSounds = false;
  bool _autoPlay = true;
  bool _highQuality = false;
  bool _crossfade = true;
  bool _showOnline = true;
  bool _readReceipts = true;
  bool _publicProfile = false;
  bool _darkMode = true;
  bool _compactMode = false;
  bool _animations = true;

  bool _isLoading = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _loadPreferences();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // Load all preferences from SharedPreferences.
  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _pushNotifications = prefs.getBool(_kPushNotifications) ?? true;
      _vibeAlerts = prefs.getBool(_kVibeAlerts) ?? true;
      _chatSounds = prefs.getBool(_kChatSounds) ?? false;
      _autoPlay = prefs.getBool(_kAutoPlay) ?? true;
      _highQuality = prefs.getBool(_kHighQuality) ?? false;
      _crossfade = prefs.getBool(_kCrossfade) ?? true;
      _showOnline = prefs.getBool(_kShowOnline) ?? true;
      _readReceipts = prefs.getBool(_kReadReceipts) ?? true;
      _publicProfile = prefs.getBool(_kPublicProfile) ?? false;
      _darkMode = prefs.getBool(_kDarkMode) ?? true;
      _compactMode = prefs.getBool(_kCompactMode) ?? false;
      _animations = prefs.getBool(_kAnimations) ?? true;
      _isLoading = false;
    });
    _animController.forward();
  }

  // Save single preference.
  Future<void> _save(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  // Toggle + auto save.
  void _toggle(String key, bool current, void Function(bool) setter) {
    final newVal = !current;
    setState(() => setter(newVal));
    _save(key, newVal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: _accentColor),
            )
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
                            bottom: Radius.circular(28),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Back + title row.
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () =>
                                      Navigator.of(context).pop(),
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
                                Expanded(
                                  child: Text(
                                    'App Preferences',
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
                            const SizedBox(height: 20),
                            // Subtitle strip.
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: _accentColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      _accentColor.withValues(alpha: 0.15),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.tune_rounded,
                                    color: _accentColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Tune your BeatRhyz experience your way',
                                    style: GoogleFonts.lexend(
                                      color: _subtitleColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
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

                          // ── Notifications ──
                          _SectionHeader(
                            emoji: '🔔',
                            title: 'Notifications',
                          ),
                          const SizedBox(height: 8),
                          _PrefCard(
                            children: [
                              _PrefToggle(
                                icon: Icons.notifications_outlined,
                                title: 'Push Notifications',
                                subtitle: 'Receive app notifications',
                                value: _pushNotifications,
                                onToggle: () => _toggle(
                                  _kPushNotifications,
                                  _pushNotifications,
                                  (v) => _pushNotifications = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.vibration_rounded,
                                title: 'Vibe Alerts',
                                subtitle:
                                    'Alert when someone vibes your track',
                                value: _vibeAlerts,
                                onToggle: () => _toggle(
                                  _kVibeAlerts,
                                  _vibeAlerts,
                                  (v) => _vibeAlerts = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.volume_up_outlined,
                                title: 'Chat Sounds',
                                subtitle: 'Play sound on new messages',
                                value: _chatSounds,
                                onToggle: () => _toggle(
                                  _kChatSounds,
                                  _chatSounds,
                                  (v) => _chatSounds = v,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Playback ──
                          _SectionHeader(
                            emoji: '🎵',
                            title: 'Playback',
                          ),
                          const SizedBox(height: 8),
                          _PrefCard(
                            children: [
                              _PrefToggle(
                                icon: Icons.play_circle_outline_rounded,
                                title: 'Auto Play',
                                subtitle: 'Auto play next track in queue',
                                value: _autoPlay,
                                onToggle: () => _toggle(
                                  _kAutoPlay,
                                  _autoPlay,
                                  (v) => _autoPlay = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.high_quality_outlined,
                                title: 'High Quality Audio',
                                subtitle: 'Uses more data',
                                value: _highQuality,
                                onToggle: () => _toggle(
                                  _kHighQuality,
                                  _highQuality,
                                  (v) => _highQuality = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.swap_horiz_rounded,
                                title: 'Crossfade',
                                subtitle: 'Smooth transition between tracks',
                                value: _crossfade,
                                onToggle: () => _toggle(
                                  _kCrossfade,
                                  _crossfade,
                                  (v) => _crossfade = v,
                                ),
                              ),
                            ],
                          ),

        

                          // ── Privacy ──
                         

                          const SizedBox(height: 22),

                          // ── Display ──
                          _SectionHeader(
                            emoji: '🎨',
                            title: 'Display',
                          ),
                          const SizedBox(height: 8),
                          _PrefCard(
                            children: [
                              _PrefToggle(
                                icon: Icons.dark_mode_outlined,
                                title: 'Dark Mode',
                                subtitle: 'Easy on the eyes, always on vibe',
                                value: _darkMode,
                                onToggle: () => _toggle(
                                  _kDarkMode,
                                  _darkMode,
                                  (v) => _darkMode = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.view_compact_outlined,
                                title: 'Compact Mode',
                                subtitle: 'Smaller cards, more content',
                                value: _compactMode,
                                onToggle: () => _toggle(
                                  _kCompactMode,
                                  _compactMode,
                                  (v) => _compactMode = v,
                                ),
                              ),
                              _divider(),
                              _PrefToggle(
                                icon: Icons.animation_outlined,
                                title: 'Animations',
                                subtitle: 'Smooth transitions & effects',
                                value: _animations,
                                onToggle: () => _toggle(
                                  _kAnimations,
                                  _animations,
                                  (v) => _animations = v,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          // ── Bottom tagline ──
                          Center(
                            child: Text(
                              '🎵 BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                color: _subtitleColor.withValues(alpha: 0.4),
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

  Widget _divider() => const Divider(
        color: _dividerColor,
        height: 1,
        thickness: 0.7,
        indent: 14,
        endIndent: 14,
      );
}

// ── Section Header with emoji ──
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

// ── Pref Card wrapper ──
class _PrefCard extends StatelessWidget {
  const _PrefCard({required this.children});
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

// ── Individual toggle row ──
class _PrefToggle extends StatelessWidget {
  const _PrefToggle({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onToggle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onToggle;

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
            // Icon badge.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: value
                    ? _accentColor.withValues(alpha: 0.18)
                    : _accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: value
                    ? _accentColor
                    : _accentColor.withValues(alpha: 0.45),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            // Title + subtitle.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.lexend(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.lexend(
                      color: _subtitleColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Custom glow toggle.
            _GlowSwitch(value: value, onToggle: onToggle),
          ],
        ),
      ),
    );
  }
}

// ── Custom glow toggle switch ──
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
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}