import 'dart:io';
import 'package:beatrhyz/bottomsheet/discover_page.dart';
import 'package:beatrhyz/bottomsheet/playing.dart';
import 'package:beatrhyz/bottomsheet/library.dart';
import 'package:beatrhyz/bottomsheet/my_music.dart';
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
  final AudioPlayer _audioPlayer = AudioPlayer(
    // ── handleAudioSessionActivation: false ──
    // just_audio won't auto resume when audio focus comes back
    // Reel pause pannidu veliya vantha → song stay paused ✅
    handleAudioSessionActivation: false,
  );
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
        // ── gain (not gainTransient) — so we get proper focus loss events ──
        androidAudioFocusGainType : AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: false, // we handle everything manually
      ));

      // ── Interruption = any other app takes audio focus (reels/video/call) ──
      // PAUSE when interrupted — NEVER auto resume
      // Reel pause pannidu veliya vantha → Android focus back kudukum
      // But we stay paused — user must press play manually
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          // ── Focus lost — pause immediately ──
          _audioPlayer.pause();
        }
        // ── Focus regained (reel paused/exited) — DO NOTHING ──
        // No auto play — user manually press play
      });

      // ── Headphone unplug — pause ──
      session.becomingNoisyEventStream.listen((_) => _audioPlayer.pause());

    } catch (e) {
      debugPrint('⚠️ [HomePage] Audio session setup failed: $e');
    }
  }

  // ── Load song — supports asset path AND local file path ──
  Future<void> _loadSong(String asset) async {
    try {
      if (mounted) setState(() => _playerReady = false);

      if (asset.startsWith('/storage/') ||
          asset.startsWith('/sdcard/')  ||
          asset.startsWith('file://')   ||
          asset.startsWith('content://')) {
        // ── Local device file — use setFilePath / URI ──
        if (asset.startsWith('content://')) {
          await _audioPlayer.setAudioSource(
              AudioSource.uri(Uri.parse(asset)));
        } else {
          await _audioPlayer.setFilePath(asset); // absolute path
        }
      } else if (asset.endsWith('.mpeg') || asset.endsWith('.ogg')) {
        // ── .mpeg asset → copy to temp .mp3 ──
        final data  = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List();
        final dir   = await getTemporaryDirectory();
        final file  = File('${dir.path}/playing_audio.mp3');
        await file.writeAsBytes(bytes);
        await _audioPlayer.setFilePath(file.path);
      } else {
        // ── Flutter asset (.mp3 in android/assets/) ──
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
        return MyMusicPage(
          key         : const ValueKey('mymusic'),
          surface     : _surface,
          dark        : _dark,
          muted       : _muted,
          accent      : _accent,
          onSongTap   : _playSong,
          player      : _audioPlayer,   // ── shared player ──
          currentAsset: _audioAsset,    // ── currently playing path ──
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
      case 1: return 'MY MUSIC';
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

      // ── Body + Mini Player overlay ──
      body: Stack(
        children: [
          // ── Main page content ──
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _currentPage,
          ),

          // ── Mini Player — show on all pages except Playing tab ──
          if (_currentNavIndex != 2 && _playerReady)
            Positioned(
              left  : 12,
              right : 12,
              bottom: 8,
              child : _buildMiniPlayer(),
            ),
        ],
      ),

      // ── Bottom Nav ──
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ── Mini Player — attractive floating card ──
  Widget _buildMiniPlayer() {
    return StreamBuilder<PlayerState>(
      stream : _audioPlayer.playerStateStream,
      builder: (_, snap) {
        final playing = snap.data?.playing ?? false;

        return GestureDetector(
          onTap: () => setState(() => _currentNavIndex = 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              // ── Dark gradient background ──
              gradient: const LinearGradient(
                colors: [Color.fromARGB(255, 116, 116, 251), Color.fromARGB(255, 128, 107, 224)],
                begin : Alignment.centerLeft,
                end   : Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow   : [
                // ── Deep shadow ──
                BoxShadow(
                  color     : const Color(0xFF6060A0).withOpacity(0.35),
                  blurRadius: 20,
                  offset    : const Offset(0, 8),
                ),
                BoxShadow(
                  color     : Colors.black.withOpacity(0.18),
                  blurRadius: 12,
                  offset    : const Offset(0, 4),
                ),
              ],
            ),
            child: Row(children: [

              // ── Album art ──
              Container(
                width : 44, height: 44,
                decoration: BoxDecoration(
                  color       : _accent.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                  border      : Border.all(
                      color: Colors.white.withOpacity(0.15), width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _albumArt.isNotEmpty
                      ? Image.asset(_albumArt,
                          fit         : BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                              Icons.music_note_rounded,
                              color: Colors.white70, size: 22))
                      : Icon(Icons.music_note_rounded,
                          color: Colors.white70, size: 22),
                ),
              ),

              const SizedBox(width: 12),

              // ── Song title + artist ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize      : MainAxisSize.min,
                  children: [
                    Text(
                      _songTitle,
                      maxLines : 1,
                      overflow : TextOverflow.ellipsis,
                      style    : GoogleFonts.lexend(
                        color     : Colors.white,
                        fontSize  : 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _songArtist,
                      maxLines : 1,
                      overflow : TextOverflow.ellipsis,
                      style    : GoogleFonts.lexend(
                          color    : Colors.white60,
                          fontSize : 11),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ── Play / Pause button ──
              GestureDetector(
                onTap: () => playing
                    ? _audioPlayer.pause()
                    : _audioPlayer.play(),
                child: Container(
                  width : 38, height: 38,
                  decoration: BoxDecoration(
                    color : Colors.white.withOpacity(0.12),
                    shape : BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withOpacity(0.20), width: 1),
                  ),
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size : 20,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // ── Next button ──
              GestureDetector(
                onTap: () => _audioPlayer.seek(
                    _audioPlayer.duration ?? Duration.zero),
                child: Container(
                  width : 38, height: 38,
                  decoration: BoxDecoration(
                    color : Colors.white.withOpacity(0.12),
                    shape : BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withOpacity(0.20), width: 1),
                  ),
                  child: const Icon(Icons.skip_next_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
            ]),
          ),
        );
      },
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
            _navItem(1, Icons.music_note_rounded,    Icons.music_note_outlined,    'My Music'),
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