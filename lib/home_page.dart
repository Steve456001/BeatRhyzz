import 'dart:io';
import 'package:beatrhyz/bottomsheet/discover_page.dart';
import 'package:beatrhyz/bottomsheet/playing.dart';
import 'package:beatrhyz/bottomsheet/library.dart';
import 'package:beatrhyz/bottomsheet/playlist_page.dart';
import 'package:beatrhyz/drawer/account_information.dart';
import 'package:beatrhyz/drawer/app_preference.dart';
import 'package:beatrhyz/drawer/help_support.dart';
import 'package:beatrhyz/drawer/security_privacy.dart';
import 'package:beatrhyz/drawer/storage_management.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:path_provider/path_provider.dart';
import 'package:beatrhyz/drawer/proflie.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _firebaseAuth = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _currentNavIndex = 0;

  // ── Current song state ──
  String _songTitle  = 'Neelothi';
  String _songArtist = 'Sooraj Santhosh • Sirai';
  String _audioAsset = 'android/assets/music/audio.mp3';
  String _albumArt   = 'android/assets/neelothi.png';

  // ── Single AudioPlayer — created once, never disposed on tab switch ──
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _playerReady = false;

  // ── Palette ──
  static const Color _bg      = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark    = Color(0xFF2C2C3E);
  static const Color _muted   = Color(0xFF9898A8);
  static const Color _accent  = Color(0xFF6060A0);

  @override
  void initState() {
    super.initState();
    // ── Setup audio session then load default song ──
    _setupAudioSession().then((_) => _loadSong(_audioAsset));
  }

  // ── Configure background audio session ──
  Future<void> _setupAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(AudioSessionConfiguration(
        avAudioSessionCategory          : AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions   : AVAudioSessionCategoryOptions.allowBluetooth |
                                          AVAudioSessionCategoryOptions.allowBluetoothA2dp,
        avAudioSessionMode              : AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions  : AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes          : const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          flags      : AndroidAudioFlags.none,
          usage      : AndroidAudioUsage.media,
        ),
        // ── Key — keeps audio playing when screen off / app backgrounded ──
        androidAudioFocusGainType : AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ));

      // ── Pause on phone call / headphone unplug ──
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          _audioPlayer.pause();
        } else {
          switch (event.type) {
            case AudioInterruptionType.pause:
            case AudioInterruptionType.duck:
              _audioPlayer.play();
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      });
      session.becomingNoisyEventStream.listen((_) => _audioPlayer.pause());
    } catch (e) {
      debugPrint('⚠️ [HomePage] Audio session setup failed: $e');
    }
  }

  // ── Load song into player ──
  Future<void> _loadSong(String asset) async {
    try {
      if (mounted) setState(() => _playerReady = false);

      if (asset.endsWith('.mpeg') || asset.endsWith('.ogg')) {
        // ── .mpeg → copy to temp .mp3 so ExoPlayer reads it ──
        final data  = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List();
        final dir   = await getTemporaryDirectory();
        final file  = File('${dir.path}/playing_audio.mp3');
        await file.writeAsBytes(bytes);
        await _audioPlayer.setFilePath(file.path);
      } else {
        // ── .mp3 / .m4a — load directly ──
        await _audioPlayer.setAsset(asset);
      }

      if (mounted) setState(() => _playerReady = true);
    } catch (e) {
      debugPrint('❌ [HomePage] Audio load error: $e');
    }
  }

  // ── Song tap from DiscoverPage → load song + switch to Playing tab ──
  void _playSong(Map<String, String> song) {
    final newAsset     = song['audioAsset']!;
    final assetChanged = newAsset != _audioAsset;

    setState(() {
      _songTitle       = song['title']!;
      _songArtist      = song['artist']!;
      _audioAsset      = newAsset;
      _albumArt        = song['albumArt']!;
      _currentNavIndex = 2; // switch to Playing tab
    });

    // ── Only reload audio if different song ──
    if (assetChanged) _loadSong(newAsset);
  }

  @override
  void dispose() {
    // ── Dispose only when app closes / logout — not on tab switch ──
    _audioPlayer.dispose();
    super.dispose();
  }

  void _openProfile() {
    Navigator.pop(context);
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const ProfliePage()));
  }

  Future<void> _logout() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged out successfully')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  Widget get _currentPage {
    switch (_currentNavIndex) {
      case 0:
        return DiscoverPage(
          key      : const ValueKey('discover'),
          surface  : _surface,
          dark     : _dark,
          muted    : _muted,
          accent   : _accent,
          onSongTap: _playSong,
        );
      case 1:
        return PlaylistPage(
          surface: _surface, dark: _dark, muted: _muted, accent: _accent,
        );
      case 2:
        // ── Pass shared player — NOT creating new player inside ──
        return NowPlayingPage(
          key        : ValueKey('$_audioAsset|$_songTitle'),
          surface    : _surface,
          dark       : _dark,
          muted      : _muted,
          accent     : _accent,
          songTitle  : _songTitle,
          songArtist : _songArtist,
          albumArt   : _albumArt,
          audioAsset : _audioAsset,
          player     : _audioPlayer,
          playerReady: _playerReady,
        );
      case 3:
        return LibraryPage(
          surface: _surface, dark: _dark, muted: _muted, accent: _accent,
        );
      default:
        return DiscoverPage(
          key      : const ValueKey('discover'),
          surface  : _surface,
          dark     : _dark,
          muted    : _muted,
          accent   : _accent,
          onSongTap: _playSong,
        );
    }
  }

  String get _pageTitle {
    switch (_currentNavIndex) {
      case 0: return 'DISCOVER';
      case 1: return 'PLAYLIST';
      case 2: return 'NOW PLAYING';
      case 3: return 'LIBRARY';
      default: return 'DISCOVER';
    }
  }

  Widget _neuIconBtn({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              const BoxShadow(color: Colors.white,
                  blurRadius: 6, offset: Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFC0C0CC).withOpacity(0.65),
                  blurRadius: 6, offset: const Offset(3, 3)),
              BoxShadow(color: const Color(0xFF6C83FF).withOpacity(0.10),
                  blurRadius: 10, offset: const Offset(0, 2)),
            ],
          ),
          child: Icon(icon, color: _dark, size: 17),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key            : _scaffoldKey,
      backgroundColor: _bg,

      // ── AppBar ──
      appBar: AppBar(
        backgroundColor          : _bg,
        elevation                : 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _neuIconBtn(
              icon : Icons.menu_rounded,
              onTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Text(
              _pageTitle,
              style: GoogleFonts.lexend(
                color        : _dark,
                fontSize     : 14,
                fontWeight   : FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            _neuIconBtn(icon: Icons.search_rounded, onTap: () {}),
          ],
        ),
      ),

      // ── Drawer ──
      drawer: Drawer(
        backgroundColor: _bg,
        child: SafeArea(
          child: Column(children: [
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(children: [
                Text('Menu',
                    style: GoogleFonts.lexend(
                        color: _dark, fontSize: 22, fontWeight: FontWeight.w700)),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child  : Divider(color: Color(0xFFD0D0DA)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _drawerItem(icon: Icons.person_outline_rounded,
                      label: 'Profile', onTap: _openProfile),
                  _drawerItem(icon: Icons.account_circle_outlined,
                      label: 'Account Information',
                      onTap: () { Navigator.pop(context); Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AccountInformationPage())); }),
                  _drawerItem(icon: Icons.tune_outlined,
                      label: 'App Preference',
                      onTap: () { Navigator.pop(context); Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AppPreferencePage())); }),
                  _drawerItem(icon: Icons.privacy_tip_outlined,
                      label: 'Security & Privacy',
                      onTap: () { Navigator.pop(context); Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const SecurityPrivacyPage())); }),
                  _drawerItem(icon: Icons.help_outline_rounded,
                      label: 'Help and Support',
                      onTap: () { Navigator.pop(context); Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const HelpSupportPage())); }),
                  _drawerItem(icon: Icons.storage_outlined,
                      label: 'Storage Management',
                      onTap: () { Navigator.pop(context); Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const StorageManagementPage())); }),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child  : Divider(color: Color(0xFFD0D0DA)),
                  ),
                  _drawerItem(
                      icon     : Icons.logout_rounded,
                      label    : 'Logout',
                      iconColor: const Color(0xFFE05C5C),
                      textColor: const Color(0xFFE05C5C),
                      onTap    : () async {
                        Navigator.pop(context);
                        await _logout();
                      }),
                ],
              ),
            ),
          ]),
        ),
      ),

      // ── Body ──
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _currentPage,
      ),

      // ── Bottom Nav ──
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() => Container(
        margin    : const EdgeInsets.fromLTRB(16, 0, 16, 20),
        padding   : const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color       : _surface,
          borderRadius: BorderRadius.circular(22),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 12, offset: const Offset(-4, -4)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                blurRadius: 12, offset: const Offset(4, 4)),
            BoxShadow(color: const Color(0xFF6060A0).withOpacity(0.10),
                blurRadius: 18, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, Icons.explore_rounded,       Icons.explore_outlined,       'Discover'),
            _navItem(1, Icons.queue_music_rounded,   Icons.queue_music_outlined,   'Playlist'),
            _navItem(2, Icons.graphic_eq_rounded,    Icons.graphic_eq_outlined,    'Playing'),
            _navItem(3, Icons.library_music_rounded, Icons.library_music_outlined, 'Library'),
          ],
        ),
      );

  Widget _navItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final active = _currentNavIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentNavIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding : const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color       : active ? _accent.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(active ? activeIcon : inactiveIcon,
                color: active ? _accent : _muted, size: 22),
            const SizedBox(height: 3),
            Text(label,
                style: GoogleFonts.lexend(
                  color     : active ? _accent : _muted,
                  fontSize  : 10,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                )),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData     icon,
    required String       label,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFF6060A0),
    Color textColor = const Color(0xFF2C2C3E),
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin    : const EdgeInsets.only(bottom: 10),
          padding   : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color       : _surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow   : [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                  blurRadius: 8, offset: const Offset(3, 3)),
            ],
          ),
          child: Row(children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 14),
            Text(label,
                style: GoogleFonts.lexend(
                    color: textColor, fontSize: 14, fontWeight: FontWeight.w500)),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded,
                color: const Color(0xFFB8B8C8), size: 13),
          ]),
        ),
      );
}