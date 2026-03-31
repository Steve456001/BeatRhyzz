import 'dart:io';
import 'package:beatrhyz/features/music/presentation/screens/discover_page.dart';
import 'package:beatrhyz/features/music/presentation/screens/now_playing_page.dart';
import 'package:beatrhyz/features/music/presentation/screens/library_page.dart';
import 'package:beatrhyz/features/music/presentation/screens/my_music_page.dart';
import 'package:beatrhyz/core/theme/theme_provider.dart';
import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:beatrhyz/main.dart';
import 'package:beatrhyz/services/popmenu/save.dart';
import 'package:beatrhyz/services/popmenu/share.dart';
import 'package:beatrhyz/services/popmenu/set_ringtone.dart';
import 'package:beatrhyz/utils/deep_link_handler.dart';
import 'package:beatrhyz/features/profile/presentation/screens/account_information.dart';
import 'package:beatrhyz/features/profile/presentation/screens/app_preference.dart';
import 'package:beatrhyz/features/profile/presentation/screens/help_support.dart';
import 'package:beatrhyz/features/profile/presentation/screens/security_privacy.dart';
import 'package:beatrhyz/features/profile/presentation/screens/storage_management.dart';
import 'package:beatrhyz/features/chat/presentation/providers/conversation_provider.dart';
import 'package:beatrhyz/features/chat/presentation/screens/conversation_list_screen.dart';
import 'package:beatrhyz/features/chat/services/chat_user_sync.dart';
import 'package:beatrhyz/utils/gradient_palette.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatrhyz/features/profile/presentation/screens/profile_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _firebaseAuth = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _currentNavIndex = 0;

  String _songTitle = 'Neelothi';
  String _songArtist = 'Sooraj Santhosh • Sirai';
  String _audioAsset = 'android/assets/music/audio.mp3';
  String _albumArt = 'android/assets/neelothi.png';

  GradientEntry _songGradient = GradientPalette.session.first;

  final List<Map<String, String>> _queue = [];
  final List<GradientEntry> _queueGrads = [];
  int _queueIdx = 0;

  final AudioPlayer _audioPlayer = AudioPlayer(
    handleAudioSessionActivation: false,
  );
  bool _playerReady = false;
  bool _autoPlay = false;

  final DeepLinkHandler _deepLinkHandler = DeepLinkHandler();
  final FocusNode _discoverSearchFocus = FocusNode();

  // ── Light palette ──
  static const Color _lBg = Color(0xFFE8E8EE);
  static const Color _lSurface = Color(0xFFEEEEF4);
  static const Color _lDark = Color(0xFF2C2C3E);
  static const Color _lMuted = Color(0xFF9898A8);
  static const Color _lAccent = Color(0xFF6060A0);

  // ── Dark palette ──
  static const Color _dBg = Color(0xFF12121A);
  static const Color _dSurface = Color(0xFF1C1C28);
  static const Color _dDark = Color(0xFFE8E8F0);
  static const Color _dMuted = Color(0xFF6868A8);
  static const Color _dAccent = Color(0xFF9090D0);

  // ── Theme-aware getters ──
  Color get _bg => _isDark ? _dBg : _lBg;
  Color get _surface => _isDark ? _dSurface : _lSurface;
  Color get _dark => _isDark ? _dDark : _lDark;
  Color get _muted => _isDark ? _dMuted : _lMuted;
  Color get _accent => _isDark ? _dAccent : _lAccent;
  bool get _isDark => ref.read(themeProvider);

  @override
  void initState() {
    super.initState();
    ChatUserSync.syncUser();
    _setupAudioSession().then((_) => _loadSong(_audioAsset));
    _deepLinkHandler.init(_playSongFromLink);
    _audioPlayer.playerStateStream.listen((state) {
      if (state.playing && _autoPlay) {
        setState(() => _autoPlay = false);
      }
    });
  }

  Future<void> _setupAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.allowBluetooth |
              AVAudioSessionCategoryOptions.allowBluetoothA2dp,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          avAudioSessionRouteSharingPolicy:
              AVAudioSessionRouteSharingPolicy.defaultPolicy,
          avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
          androidAudioAttributes: const AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            flags: AndroidAudioFlags.none,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: false,
        ),
      );
      session.interruptionEventStream.listen((event) {
        if (event.begin) _audioPlayer.pause();
      });
      session.becomingNoisyEventStream.listen((_) => _audioPlayer.pause());
    } catch (e) {
      debugPrint('⚠️ [HomePage] Audio session setup failed: $e');
    }
  }

  Future<void> _loadSong(String asset) async {
    try {
      if (mounted) setState(() => _playerReady = false);
      if (asset.startsWith('http://') || asset.startsWith('https://')) {
        await _audioPlayer.setUrl(asset);
        if (mounted) setState(() => _playerReady = true);
        return;
      }
      if (asset.startsWith('/storage/') ||
          asset.startsWith('/sdcard/') ||
          asset.startsWith('file://') ||
          asset.startsWith('content://')) {
        if (asset.startsWith('content://')) {
          await _audioPlayer.setAudioSource(AudioSource.uri(Uri.parse(asset)));
        } else {
          await _audioPlayer.setFilePath(asset);
        }
      } else if (asset.endsWith('.mpeg') || asset.endsWith('.ogg')) {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List();
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/playing_audio.mp3');
        await file.writeAsBytes(bytes);
        await _audioPlayer.setFilePath(file.path);
      } else {
        await _audioPlayer.setAsset(asset);
      }
      if (mounted) setState(() => _playerReady = true);
    } catch (e) {
      debugPrint('❌ [HomePage] Audio load error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load audio: $e'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void setQueue(
    List<Map<String, String>> songs,
    List<GradientEntry> grads,
    int startIndex,
  ) {
    _queue.clear();
    _queueGrads.clear();
    _queue.addAll(songs);
    _queueGrads.addAll(grads);
    _queueIdx = startIndex.clamp(0, songs.isEmpty ? 0 : songs.length - 1);
  }

  void _playSong(Map<String, String> song, GradientEntry grad) {
    final newAsset = song['audioAsset']!;
    final assetChanged = newAsset != _audioAsset;
    _autoPlay = true;
    final existingIdx = _queue.indexWhere((s) => s['audioAsset'] == newAsset);
    if (existingIdx >= 0) {
      _queueIdx = existingIdx;
    } else {
      final insertAt = (_queueIdx + 1).clamp(0, _queue.length);
      _queue.insert(insertAt, song);
      _queueGrads.insert(insertAt, grad);
      _queueIdx = insertAt;
    }
    setState(() {
      _songTitle = song['title']!;
      _songArtist = song['artist']!;
      _audioAsset = newAsset;
      _albumArt = song['albumArt'] ?? '';
      _songGradient = grad;
      _currentNavIndex = 2;
    });
    if (assetChanged) _loadSong(newAsset);
  }

  void _playSongWithQueue(
    Map<String, String> song,
    GradientEntry grad,
    List<Map<String, String>> newQueue,
    List<GradientEntry> newQueueGrads,
  ) {
    final newAsset = song['audioAsset']!;
    final assetChanged = newAsset != _audioAsset;
    _autoPlay = true;
    _queue.clear();
    _queueGrads.clear();
    _queue.addAll(newQueue);
    _queueGrads.addAll(newQueueGrads);
    final idx = newQueue.indexWhere((s) => s['audioAsset'] == newAsset);
    _queueIdx = idx >= 0 ? idx : 0;
    setState(() {
      _songTitle = song['title']!;
      _songArtist = song['artist']!;
      _audioAsset = newAsset;
      _albumArt = song['albumArt'] ?? '';
      _songGradient = grad;
      _currentNavIndex = 2;
    });
    if (assetChanged) _loadSong(newAsset);
  }

  void _playNext() {
    if (_queue.isEmpty || _queueIdx >= _queue.length - 1) return;
    _queueIdx++;
    _applyQueueSong();
  }

  void _playPrev() {
    if (_queue.isEmpty || _queueIdx <= 0) return;
    _queueIdx--;
    _applyQueueSong();
  }

  void _applyQueueSong() {
    _autoPlay = true;
    final song = _queue[_queueIdx];
    final grad = _queueGrads[_queueIdx];
    setState(() {
      _songTitle = song['title']!;
      _songArtist = song['artist']!;
      _audioAsset = song['audioAsset']!;
      _albumArt = song['albumArt'] ?? '';
      _songGradient = grad;
    });
    _loadSong(_audioAsset);
  }

  @override
  void dispose() {
    _deepLinkHandler.dispose();
    _discoverSearchFocus.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _playSongFromLink(String title, String artist, String? url) {
    _autoPlay = true;
    final asset = url ?? 'android/assets/music/audio.mp3';
    setState(() {
      _songTitle = title;
      _songArtist = artist;
      _audioAsset = asset;
      _albumArt = '';
      _songGradient = GradientPalette.session.first;
      _currentNavIndex = 2;
    });
    _loadSong(asset);
  }

  void _openProfile() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfliePage()),
    );
  }

  Future<void> _logout() async {
    try {
      await _audioPlayer.stop();
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
      await Supabase.instance.client.auth.signOut();
      // Clear user cache so next login fetches fresh user data.
      // This prevents cross-user cache pollution (User B seeing User A's data)
      clearUserCache();
      if (!mounted) return;

      // AuthGate-ku pushAndRemoveUntil pannrom
      // stack-la irukka ellathayum clear panni
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  // ── Neumorphic shadows — dark/light aware ──
  List<BoxShadow> _neuShadow({double blur = 8, double offset = 3}) {
    if (_isDark) return [];
    return [
      BoxShadow(
        color: Colors.white.withOpacity(0.90),
        blurRadius: blur,
        offset: Offset(-offset, -offset),
      ),
      BoxShadow(
        color: const Color(0xFFA8A8B8).withOpacity(0.40),
        blurRadius: blur,
        offset: Offset(offset, offset),
      ),
    ];
  }

  Widget get _currentPage {
    switch (_currentNavIndex) {
      case 0:
        return DiscoverPage(
          key: const ValueKey('discover'),
          surface: _surface,
          dark: _dark,
          muted: _muted,
          accent: _accent,
          isDark: _isDark,
          onSongTap: _playSong,
          onQueueSet: setQueue,
          player: _audioPlayer,
          currentAsset: _audioAsset,
          searchFocusNode: _discoverSearchFocus,
          onArtistSongTap: _playSongWithQueue,
        );
      case 1:
        return MyMusicPage(
          key: const ValueKey('mymusic'),
          surface: _surface,
          dark: _dark,
          muted: _muted,
          accent: _accent,
          isDark: _isDark,
          onSongTap: (song) => _playSong(song, GradientPalette.session.first),
          player: _audioPlayer,
          currentAsset: _audioAsset,
        );
      case 2:
        return NowPlayingPage(
          key: ValueKey('$_audioAsset|$_songTitle'),
          surface: _surface,
          dark: _dark,
          muted: _muted,
          accent: _accent,
          songTitle: _songTitle,
          songArtist: _songArtist,
          albumArt: _albumArt,
          audioAsset: _audioAsset,
          player: _audioPlayer,
          playerReady: _playerReady,
          songGradient: _songGradient,
          autoPlay: _autoPlay,
          isDark: _isDark,
          onNext: _queueIdx < _queue.length - 1 ? _playNext : null,
          onPrev: _queueIdx > 0 ? _playPrev : null,
        );
      case 3:
        return LibraryPage(
          surface: _surface,
          dark: _dark,
          muted: _muted,
          accent: _accent,
          isDark: _isDark,
          onSongTap: _playSong,
        );
      case 4:
        return const ConversationListScreen();
      default:
        return DiscoverPage(
          key: const ValueKey('discover'),
          surface: _surface,
          dark: _dark,
          muted: _muted,
          accent: _accent,
          isDark: _isDark,
          onSongTap: _playSong,
          onQueueSet: setQueue,
          player: _audioPlayer,
          currentAsset: _audioAsset,
          searchFocusNode: _discoverSearchFocus,
          onArtistSongTap: _playSongWithQueue,
        );
    }
  }

  String get _pageTitle {
    switch (_currentNavIndex) {
      case 0:
        return 'DISCOVER';
      case 1:
        return 'MY MUSIC';
      case 2:
        return 'NOW PLAYING';
      case 3:
        return 'LIBRARY';
      case 4:
        return 'CHAT';
      default:
        return 'DISCOVER';
    }
  }

  Widget _neuIconBtn({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _isDark ? _dSurface : Colors.white,
            borderRadius: BorderRadius.circular(11),
            boxShadow: _neuShadow(),
          ),
          child: Icon(icon, color: _dark, size: 17),
        ),
      );

  @override
  Widget build(BuildContext context) {
    ref.watch(themeProvider);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _bg,

      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _neuIconBtn(
              icon: Icons.menu_rounded,
              onTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Text(
              _pageTitle,
              style: GoogleFonts.lexend(
                color: _dark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            _currentNavIndex == 2
                ? PopupMenuButton<String>(
                    icon: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _isDark ? _dSurface : Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: _neuShadow(),
                      ),
                      child: Icon(
                        Icons.more_vert_rounded,
                        color: _dark,
                        size: 17,
                      ),
                    ),
                    color: _surface,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onSelected: (val) {
                      if (val == 'save') {
                        SaveService.saveSong(
                          context: context,
                          audioAsset: _audioAsset,
                          title: _songTitle,
                          accentColor: _songGradient.accentColor,
                        );
                        // Also track in downloads
                        ref
                            .read(downloadsProvider)
                            .add(
                              SongItem(
                                title: _songTitle,
                                artist: _songArtist,
                                audioAsset: _audioAsset,
                                albumArt: _albumArt,
                              ),
                            );
                      }
                      if (val == 'playlist') {
                        _showAddToPlaylist(context);
                      }
                      if (val == 'share') {
                        ShareService.shareSong(
                          context: context,
                          title: _songTitle,
                          artist: _songArtist,
                          audioAsset: _audioAsset,
                          accentColor: _songGradient.accentColor,
                        );
                      }
                      if (val == 'ringtone') {
                        SetRingtoneService.setRingtone(
                          context: context,
                          audioAsset: _audioAsset,
                          title: _songTitle,
                          accentColor: _songGradient.accentColor,
                        );
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'queue',
                        child: Row(
                          children: [
                            Icon(
                              Icons.queue_music_rounded,
                              color: _accent,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Queue',
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'playlist',
                        child: Row(
                          children: [
                            Icon(
                              Icons.playlist_add_rounded,
                              color: _accent,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Add to Playlist',
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'share',
                        child: Row(
                          children: [
                            Icon(
                              Icons.share_outlined,
                              color: _accent,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Share',
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'save',
                        child: Row(
                          children: [
                            Icon(
                              Icons.download_outlined,
                              color: _accent,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Save',
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'ringtone',
                        child: Row(
                          children: [
                            Icon(
                              Icons.notifications_active_outlined,
                              color: _accent,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Set Ringtone',
                              style: GoogleFonts.lexend(
                                color: _dark,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : _neuIconBtn(
                    icon: Icons.search_rounded,
                    onTap: () {
                      setState(() => _currentNavIndex = 0);
                      Future.delayed(const Duration(milliseconds: 120), () {
                        _discoverSearchFocus.requestFocus();
                      });
                    },
                  ),
          ],
        ),
      ),

      drawer: Drawer(
        backgroundColor: _bg,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Text(
                      'Menu',
                      style: GoogleFonts.lexend(
                        color: _dark,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Divider(
                  color: _isDark
                      ? const Color(0xFF2C2C3E)
                      : const Color(0xFFD0D0DA),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _drawerItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Profile',
                      onTap: _openProfile,
                    ),
                    _drawerItem(
                      icon: Icons.account_circle_outlined,
                      label: 'Account Information',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AccountInformationPage(),
                          ),
                        );
                      },
                    ),
                    _drawerItem(
                      icon: Icons.tune_outlined,
                      label: 'App Preference',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AppPreferencePage(),
                          ),
                        );
                      },
                    ),
                    _drawerItem(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Security & Privacy',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecurityPrivacyPage(),
                          ),
                        );
                      },
                    ),
                    _drawerItem(
                      icon: Icons.help_outline_rounded,
                      label: 'Help and Support',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HelpSupportPage(),
                          ),
                        );
                      },
                    ),
                    _drawerItem(
                      icon: Icons.storage_outlined,
                      label: 'Storage Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StorageManagementPage(),
                          ),
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Divider(
                        color: _isDark
                            ? const Color(0xFF2C2C3E)
                            : const Color(0xFFD0D0DA),
                      ),
                    ),
                    _drawerItem(
                      icon: Icons.logout_rounded,
                      label: 'Logout',
                      iconColor: const Color(0xFFE05C5C),
                      textColor: const Color(0xFFE05C5C),
                      onTap: () async {
                        Navigator.pop(context);
                        await _logout();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      body: Stack(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _currentPage,
          ),
          if (_currentNavIndex != 2 && _playerReady)
            Positioned(
              left: 12,
              right: 12,
              bottom: 8,
              child: _buildMiniPlayer(),
            ),
        ],
      ),

      bottomNavigationBar: _buildBottomNav(),
    );
  }

  void _showAddToPlaylist(BuildContext context) {
    final provider = ref.read(playlistsProvider);
    final playlists = provider.playlists;
    final song = SongItem(
      title: _songTitle,
      artist: _songArtist,
      audioAsset: _audioAsset,
      albumArt: _albumArt,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.85,
          minChildSize: 0.35,
          builder: (_, ctrl) => Column(
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC0C0CC),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(Icons.playlist_add_rounded, color: _accent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Add to Playlist',
                      style: GoogleFonts.lexend(
                        color: _dark,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _showCreateAndAdd(context, song);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'New',
                          style: GoogleFonts.lexend(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: playlists.isEmpty
                    ? Center(
                        child: Text(
                          'No playlists. Tap New to create one.',
                          style: GoogleFonts.lexend(
                            color: _muted,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: ctrl,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: playlists.length,
                        itemBuilder: (_, i) {
                          final pl = playlists[i];
                          return GestureDetector(
                            onTap: () {
                              provider.addSong(i, song);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Added to ${pl.name}',
                                    style: GoogleFonts.lexend(
                                      color: Colors.white,
                                    ),
                                  ),
                                  backgroundColor: _accent,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  margin: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    12,
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: _surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _accent.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.queue_music_rounded,
                                      color: _accent,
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
                                          pl.name,
                                          style: GoogleFonts.lexend(
                                            color: _dark,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${pl.songs.length} songs',
                                          style: GoogleFonts.lexend(
                                            color: _muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.add_rounded,
                                    color: _accent,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateAndAdd(BuildContext context, SongItem song) {
    final ctrl = TextEditingController();
    final provider = ref.read(playlistsProvider);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'New Playlist',
          style: GoogleFonts.lexend(color: _dark, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: GoogleFonts.lexend(color: _dark),
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: GoogleFonts.lexend(color: _muted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _accent.withOpacity(0.40)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: _accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: _muted)),
          ),
          TextButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                await provider.createPlaylist(name);
                final idx = provider.playlists.length - 1;
                await provider.addSong(idx, song);
                if (context.mounted) Navigator.pop(context);
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Added to $name',
                        style: GoogleFonts.lexend(color: Colors.white),
                      ),
                      backgroundColor: _accent,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      duration: const Duration(seconds: 2),
                    ),
                  );
              }
            },
            child: Text(
              'Create & Add',
              style: GoogleFonts.lexend(
                color: _accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPlayer() {
    return StreamBuilder<bool>(
      stream: _audioPlayer.playingStream,
      builder: (_, snap) {
        final isPlaying = snap.data ?? false;
        return GestureDetector(
          onTap: () => setState(() => _currentNavIndex = 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_songGradient.accentColor, _songGradient.shadowColor],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _songGradient.shadowColor.withOpacity(0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: _songGradient.accentColor.withOpacity(0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.15),
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _albumArt.startsWith('http')
                        ? Image.network(
                            _albumArt,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.music_note_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                          )
                        : _albumArt.isNotEmpty
                        ? Image.asset(
                            _albumArt,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.music_note_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                          )
                        : const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _songTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _songArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.lexend(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () =>
                      isPlaying ? _audioPlayer.pause() : _audioPlayer.play(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.20),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _playNext,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.20),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.skip_next_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    final unreadCount = ref.watch(totalUnreadCountProvider);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _neuShadow(blur: 12, offset: 4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(
            0,
            Icons.explore_rounded,
            Icons.explore_outlined,
            'Discover',
          ),
          _navItem(
            1,
            Icons.music_note_rounded,
            Icons.music_note_outlined,
            'My Music',
          ),
          _navItem(
            2,
            Icons.graphic_eq_rounded,
            Icons.graphic_eq_outlined,
            'Playing',
          ),
          _navItem(
            3,
            Icons.library_music_rounded,
            Icons.library_music_outlined,
            'Library',
          ),
          _navItem(
            4,
            Icons.chat_bubble_rounded,
            Icons.chat_bubble_outline_rounded,
            'Chat',
            badgeCount: unreadCount,
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    int index,
    IconData activeIcon,
    IconData inactiveIcon,
    String label, {
    int badgeCount = 0,
  }) {
    final active = _currentNavIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentNavIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? _accent.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  active ? activeIcon : inactiveIcon,
                  color: active ? _accent : _muted,
                  size: 22,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE05C5C),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.lexend(
                color: active ? _accent : _muted,
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _neuShadow(),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? _accent, size: 20),
          const SizedBox(width: 14),
          Text(
            label,
            style: GoogleFonts.lexend(
              color: textColor ?? _dark,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Icon(Icons.arrow_forward_ios_rounded, color: _muted, size: 13),
        ],
      ),
    ),
  );
}
