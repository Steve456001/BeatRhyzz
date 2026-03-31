import 'package:beatrhyz/core/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencePage extends ConsumerStatefulWidget {
  const AppPreferencePage({super.key});

  @override
  ConsumerState<AppPreferencePage> createState() => _AppPreferencePageState();
}

class _AppPreferencePageState extends ConsumerState<AppPreferencePage>
    with SingleTickerProviderStateMixin {
  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark = Color(0xFF2C2C3E);
  static const Color _muted = Color(0xFF9898A8);
  static const Color _accent = Color(0xFF6060A0);

  static const _kPushNotifications = 'pref_push_notifications';
  static const _kVibeAlerts = 'pref_vibe_alerts';
  static const _kChatSounds = 'pref_chat_sounds';
  static const _kAutoPlay = 'pref_auto_play';
  static const _kHighQuality = 'pref_high_quality';
  static const _kCrossfade = 'pref_crossfade';
  static const _kCompactMode = 'pref_compact_mode';
  static const _kAnimations = 'pref_animations';

  bool _pushNotifications = true;
  bool _vibeAlerts = true;
  bool _chatSounds = false;
  bool _autoPlay = true;
  bool _highQuality = false;
  bool _crossfade = true;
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
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _loadPreferences();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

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
      _compactMode = prefs.getBool(_kCompactMode) ?? false;
      _animations = prefs.getBool(_kAnimations) ?? true;
      _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    // ── Read dark mode from ThemeProvider ──
    final isDark = ref.watch(themeProvider);

    // ── Use dark-aware colors when this page is open ──
    final pageBg = isDark ? const Color(0xFF12121A) : _bg;
    final pageSurface = isDark ? const Color(0xFF1C1C28) : _surface;
    final pageText = isDark ? const Color(0xFFE8E8F0) : _dark;
    final pageMuted = isDark ? const Color(0xFF6868A8) : _muted;
    final pageAccent = isDark ? const Color(0xFF9090D0) : _accent;

    return Scaffold(
      backgroundColor: pageBg,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: pageAccent))
          : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: Row(
                            children: [
                              _neuIconBtn(
                                icon: Icons.arrow_back_ios_new_rounded,
                                onTap: () => Navigator.of(context).pop(),
                                surface: pageSurface,
                                text: pageText,
                                isDark: isDark,
                              ),
                              Expanded(
                                child: Text(
                                  'App Preferences',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.lexend(
                                    color: pageText,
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

                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: _card(
                          surface: pageSurface,
                          isDark: isDark,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  color: pageAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Tune your BeatRhyz experience your way',
                                  style: GoogleFonts.lexend(
                                    color: pageMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // ── Notifications ──
                          _sectionHeader('Notifications', pageAccent),
                          const SizedBox(height: 10),
                          _neuCard(
                            surface: pageSurface,
                            isDark: isDark,
                            children: [
                              _prefToggle(
                                icon: Icons.notifications_outlined,
                                title: 'Push Notifications',
                                subtitle: 'Receive app notifications',
                                value: _pushNotifications,
                                onToggle: () => _toggle(
                                  _kPushNotifications,
                                  _pushNotifications,
                                  (v) => _pushNotifications = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.vibration_rounded,
                                title: 'Vibe Alerts',
                                subtitle: 'Alert when someone vibes your track',
                                value: _vibeAlerts,
                                onToggle: () => _toggle(
                                  _kVibeAlerts,
                                  _vibeAlerts,
                                  (v) => _vibeAlerts = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.volume_up_outlined,
                                title: 'Chat Sounds',
                                subtitle: 'Play sound on new messages',
                                value: _chatSounds,
                                onToggle: () => _toggle(
                                  _kChatSounds,
                                  _chatSounds,
                                  (v) => _chatSounds = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Playback ──
                          _sectionHeader('Playback', pageAccent),
                          const SizedBox(height: 10),
                          _neuCard(
                            surface: pageSurface,
                            isDark: isDark,
                            children: [
                              _prefToggle(
                                icon: Icons.play_circle_outline_rounded,
                                title: 'Auto Play',
                                subtitle: 'Auto play next track in queue',
                                value: _autoPlay,
                                onToggle: () => _toggle(
                                  _kAutoPlay,
                                  _autoPlay,
                                  (v) => _autoPlay = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.high_quality_outlined,
                                title: 'High Quality Audio',
                                subtitle: 'Uses more data',
                                value: _highQuality,
                                onToggle: () => _toggle(
                                  _kHighQuality,
                                  _highQuality,
                                  (v) => _highQuality = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.swap_horiz_rounded,
                                title: 'Crossfade',
                                subtitle: 'Smooth transition between tracks',
                                value: _crossfade,
                                onToggle: () => _toggle(
                                  _kCrossfade,
                                  _crossfade,
                                  (v) => _crossfade = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // ── Display ──
                          _sectionHeader('Display', pageAccent),
                          const SizedBox(height: 10),
                          _neuCard(
                            surface: pageSurface,
                            isDark: isDark,
                            children: [
                              // ── Dark mode — uses ThemeProvider ──
                              _prefToggle(
                                icon: Icons.dark_mode_outlined,
                                title: 'Dark Mode',
                                subtitle: 'Easy on the eyes, always on vibe',
                                value: isDark,
                                onToggle: () => ref
                                    .read(themeProvider.notifier)
                                    .setDark(!isDark),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.view_compact_outlined,
                                title: 'Compact Mode',
                                subtitle: 'Smaller cards, more content',
                                value: _compactMode,
                                onToggle: () => _toggle(
                                  _kCompactMode,
                                  _compactMode,
                                  (v) => _compactMode = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                              _divider(isDark),
                              _prefToggle(
                                icon: Icons.animation_outlined,
                                title: 'Animations',
                                subtitle: 'Smooth transitions & effects',
                                value: _animations,
                                onToggle: () => _toggle(
                                  _kAnimations,
                                  _animations,
                                  (v) => _animations = v,
                                ),
                                text: pageText,
                                muted: pageMuted,
                                accent: pageAccent,
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          Center(
                            child: Text(
                              '🎵  BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                color: pageMuted.withOpacity(0.5),
                                fontSize: 12,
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

  Widget _neuIconBtn({
    required IconData icon,
    required VoidCallback onTap,
    required Color surface,
    required Color text,
    required bool isDark,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.40),
                  blurRadius: 8,
                  offset: const Offset(3, 3),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(-3, -3),
                ),
              ]
            : [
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
      child: Icon(icon, color: text, size: 18),
    ),
  );

  Widget _card({
    required Color surface,
    required bool isDark,
    required Widget child,
  }) => Container(
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(12),
      boxShadow: isDark
          ? [
              BoxShadow(
                color: Colors.black.withOpacity(0.40),
                blurRadius: 8,
                offset: const Offset(3, 3),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(-3, -3),
              ),
            ]
          : [
              BoxShadow(
                color: Colors.white.withOpacity(0.90),
                blurRadius: 8,
                offset: const Offset(-3, -3),
              ),
              BoxShadow(
                color: const Color(0xFFA8A8B8).withOpacity(0.40),
                blurRadius: 8,
                offset: const Offset(3, 3),
              ),
            ],
    ),
    child: child,
  );

  Widget _neuCard({
    required Color surface,
    required bool isDark,
    required List<Widget> children,
  }) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      boxShadow: isDark
          ? [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 12,
                offset: const Offset(4, 4),
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(-4, -4),
              ),
            ]
          : [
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
    child: Column(children: children),
  );

  Widget _sectionHeader(String title, Color accent) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 2),
    child: Text(
      title.toUpperCase(),
      style: GoogleFonts.lexend(
        color: accent,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
      ),
    ),
  );

  Widget _prefToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required VoidCallback onToggle,
    required Color text,
    required Color muted,
    required Color accent,
  }) => InkWell(
    onTap: onToggle,
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: value
                  ? accent.withOpacity(0.18)
                  : accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: value ? accent : accent.withOpacity(0.40),
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.lexend(
                    color: text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.lexend(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _NeuSwitch(value: value, onToggle: onToggle, accent: accent),
        ],
      ),
    ),
  );

  Widget _divider(bool isDark) => Divider(
    color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFD0D0DA),
    height: 1,
    thickness: 0.7,
    indent: 14,
    endIndent: 14,
  );
}

class _NeuSwitch extends StatelessWidget {
  const _NeuSwitch({
    required this.value,
    required this.onToggle,
    required this.accent,
  });
  final bool value;
  final VoidCallback onToggle;
  final Color accent;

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
          color: value ? accent.withOpacity(0.85) : const Color(0xFFD0D0DA),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.80),
              blurRadius: 4,
              offset: const Offset(-2, -2),
            ),
            BoxShadow(
              color: const Color(0xFFA8A8B8).withOpacity(0.45),
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
            if (value)
              BoxShadow(
                color: accent.withOpacity(0.30),
                blurRadius: 8,
                spreadRadius: 1,
              ),
          ],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
