import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';

class NowPlayingPage extends StatefulWidget {
  const NowPlayingPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.player,       // ← shared player from HomePage
    required this.playerReady,  // ← is audio loaded and ready
    // ── Song data passed from outside ──
    this.songTitle  = 'Neelothi',
    this.songArtist = 'Sooraj Santhosh • Sirai',
    this.audioAsset = 'android/assets/music/audio.mp3',
    this.albumArt   = 'android/assets/neelothi.png',
  });
  final Color       surface, dark, muted, accent;
  final AudioPlayer player;
  final bool        playerReady;
  final String      songTitle, songArtist, audioAsset, albumArt;

  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage>
    with SingleTickerProviderStateMixin {

  bool _isFav     = false;
  bool _isShuffle = false;
  bool _isRepeat  = false;

  late AnimationController _rotateCtrl;

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
      vsync   : this,
      duration: const Duration(seconds: 8),
    );

    // ── Sync rotation with shared player state ──
    widget.player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {});
      if (state.playing) {
        _rotateCtrl.repeat();
      } else {
        _rotateCtrl.stop();
      }
    });

    // ── If already playing, start rotation immediately ──
    if (widget.player.playing) _rotateCtrl.repeat();

    // ── DO NOT auto play on page open ──
    // Only play when user taps a song (handled in didUpdateWidget)
  }

  @override
  void didUpdateWidget(NowPlayingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ── New song tapped (audioAsset changed) + playerReady → auto play ──
    final songChanged = oldWidget.audioAsset != widget.audioAsset;
    if (songChanged && widget.playerReady && !widget.player.playing) {
      widget.player.play();
    }
    // ── Same song, playerReady false→true (just loaded) + song was tapped ──
    if (!oldWidget.playerReady && widget.playerReady && songChanged) {
      widget.player.play();
    }
  }

  @override
  void dispose() {
    // ── Only dispose animation — NOT the player ──
    // Player lives in HomePage and must continue playing
    _rotateCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '0:00';
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Play / Pause using shared player ──
  Future<void> _togglePlayPause() async {
    if (!widget.playerReady) return;
    widget.player.playing
        ? await widget.player.pause()
        : await widget.player.play();
  }

  Future<void> _toggleShuffle() async {
    setState(() => _isShuffle = !_isShuffle);
    await widget.player.setShuffleModeEnabled(_isShuffle);
  }

  Future<void> _toggleRepeat() async {
    setState(() => _isRepeat = !_isRepeat);
    await widget.player.setLoopMode(
        _isRepeat ? LoopMode.one : LoopMode.off);
  }

  @override
  Widget build(BuildContext context) {
    final surface = widget.surface;
    final dark    = widget.dark;
    final muted   = widget.muted;
    final accent  = widget.accent;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
      child: Column(children: [

        // ── Outer neu card: album art + song info ──
        Container(
          width  : double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color       : surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow   : [
              const BoxShadow(
                color     : Colors.white,
                blurRadius: 16,
                offset    : Offset(-6, -6),
              ),
              BoxShadow(
                color     : const Color(0xFFA8A8B8).withOpacity(0.55),
                blurRadius: 16,
                offset    : const Offset(6, 6),
              ),
            ],
          ),
          child: Column(children: [
            // ── Inner album art — fixed height ──
            Container(
              width : double.infinity,
              height: 300,
              decoration: BoxDecoration(
                color       : surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow   : [
                  const BoxShadow(
                      color: Colors.white, blurRadius: 8, offset: Offset(-3, -3)),
                  BoxShadow(
                      color: const Color(0xFFA8A8B8).withOpacity(0.50),
                      blurRadius: 8, offset: const Offset(3, 3)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  widget.albumArt,
                  width    : double.infinity,
                  height   : 260,
                  fit      : BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => Container(
                    height: 260,
                    color : surface,
                    child : Center(
                      child: AnimatedBuilder(
                        animation: _rotateCtrl,
                        builder  : (_, child) => Transform.rotate(
                          angle: _rotateCtrl.value * 2 * 3.14159,
                          child: child,
                        ),
                        child: Container(
                          width : 100, height: 100,
                          decoration: BoxDecoration(
                            shape    : BoxShape.circle,
                            color    : accent.withOpacity(0.12),
                            boxShadow: [
                              BoxShadow(color: accent.withOpacity(0.20),
                                  blurRadius: 18, spreadRadius: 2),
                            ],
                          ),
                          child: Icon(Icons.music_note_rounded,
                              color: accent, size: 46),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Artist + Song title + Heart ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.songArtist,
                          style: GoogleFonts.lexend(
                              color: muted, fontSize: 12,
                              fontWeight: FontWeight.w400)),
                      const SizedBox(height: 2),
                      Text(widget.songTitle,
                          style: GoogleFonts.lexend(
                              color: dark, fontSize: 18,
                              fontWeight: FontWeight.w700, height: 1.1)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _isFav = !_isFav),
                  child: Icon(
                    _isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _isFav ? const Color(0xFFE05C5C) : muted,
                    size : 24,
                  ),
                ),
              ],
            ),
          ]),
        ),

        const SizedBox(height: 15),

        // ── Shuffle + Repeat + Time ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.30),
                  blurRadius: 8, offset: const Offset(3, 3)),
            ],
          ),
          child: !widget.playerReady
              // ── Loading state ──
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: accent)),
                    const SizedBox(width: 10),
                    Text('Preparing audio...',
                        style: GoogleFonts.lexend(
                            color: muted, fontSize: 12)),
                  ],
                )
              // ── Ready state ──
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // ── Current position ──
                    StreamBuilder<Duration>(
                      stream : widget.player.positionStream,
                      builder: (_, snap) => Text(
                          _formatDuration(snap.data),
                          style: GoogleFonts.lexend(
                              color: muted, fontSize: 12)),
                    ),
                    // ── Shuffle toggle ──
                    GestureDetector(
                      onTap: _toggleShuffle,
                      child: Icon(Icons.shuffle_rounded,
                          color: _isShuffle ? accent : muted, size: 22),
                    ),
                    // ── Repeat toggle ──
                    GestureDetector(
                      onTap: _toggleRepeat,
                      child: Icon(Icons.repeat_rounded,
                          color: _isRepeat ? accent : muted, size: 22),
                    ),
                    // ── Total duration ──
                    StreamBuilder<Duration?>(
                      stream : widget.player.durationStream,
                      builder: (_, snap) => Text(
                          _formatDuration(snap.data),
                          style: GoogleFonts.lexend(
                              color: muted, fontSize: 12)),
                    ),
                  ],
                ),
        ),

        const SizedBox(height: 12),

        // ── Progress bar — seekable ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.30),
                  blurRadius: 8, offset: const Offset(3, 3)),
            ],
          ),
          child: StreamBuilder<Duration>(
            stream : widget.player.positionStream,
            builder: (_, posSnap) => StreamBuilder<Duration?>(
              stream : widget.player.durationStream,
              builder: (_, durSnap) {
                final pos = posSnap.data ?? Duration.zero;
                final dur = durSnap.data ?? Duration.zero;
                final val = dur.inMilliseconds > 0
                    ? (pos.inMilliseconds / dur.inMilliseconds)
                        .clamp(0.0, 1.0)
                    : 0.0;
                return SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor  : const Color(0xFF4CAF50),
                    inactiveTrackColor: const Color(0xFFD0D0DA),
                    thumbColor        : const Color(0xFF4CAF50),
                    thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7),
                    overlayShape: SliderComponentShape.noOverlay,
                    trackHeight : 5,
                  ),
                  child: Slider(
                    value    : val,
                    onChanged: widget.playerReady
                        ? (v) => widget.player.seek(Duration(
                            milliseconds:
                                (v * dur.inMilliseconds).round()))
                        : null,
                  ),
                );
              },
            ),
          ),
        ),

        const SizedBox(height: 20),

        // ── Playback Controls: prev / play-pause / next ──
        Row(children: [
          // ── Previous — seek to start ──
          Expanded(
            child: _bigCtrlBtn(
              surface: surface, dark: dark,
              icon : Icons.skip_previous_rounded,
              onTap: () => widget.player.seek(Duration.zero),
            ),
          ),
          const SizedBox(width: 12),
          // ── Play / Pause — wider center ──
          Expanded(
            flex: 2,
            child: StreamBuilder<PlayerState>(
              stream : widget.player.playerStateStream,
              builder: (_, snap) {
                final playing = snap.data?.playing ?? false;
                return !widget.playerReady
                    ? _bigCtrlBtn(
                        surface: surface, dark: dark,
                        icon: Icons.hourglass_empty_rounded,
                        color: muted, onTap: () {})
                    : _bigCtrlBtn(
                        surface : surface, dark: dark,
                        icon    : playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        onTap   : _togglePlayPause,
                        iconSize: 34,
                      );
              },
            ),
          ),
          const SizedBox(width: 12),
          // ── Next — seek to end ──
          Expanded(
            child: _bigCtrlBtn(
              surface: surface, dark: dark,
              icon : Icons.skip_next_rounded,
              onTap: () => widget.player.seek(
                  widget.player.duration ?? Duration.zero),
            ),
          ),
        ]),

        const SizedBox(height: 20),

        // ── Queue / Share / Save actions ──
        Row(children: [
          Expanded(child: _actionTile(surface: surface, accent: accent,
              icon: Icons.queue_music_rounded,
              label: 'Queue', onTap: () {})),
          const SizedBox(width: 12),
          Expanded(child: _actionTile(surface: surface, accent: accent,
              icon: Icons.share_outlined,
              label: 'Share', onTap: () {})),
          const SizedBox(width: 12),
          Expanded(child: _actionTile(surface: surface, accent: accent,
              icon: Icons.download_outlined,
              label: 'Save', onTap: () {})),
        ]),
      ]),
    );
  }

  // ── Big neumorphic control button ──
  Widget _bigCtrlBtn({
    required Color        surface,
    required Color        dark,
    required IconData     icon,
    required VoidCallback onTap,
    Color?  color,
    double  iconSize = 26,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height    : 54,
          decoration: BoxDecoration(
            color       : surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow   : [
              BoxShadow(color: Colors.white.withOpacity(0.95),
                  blurRadius: 10, offset: const Offset(-4, -4)),
              BoxShadow(color: const Color(0xFFB0B0C4).withOpacity(0.55),
                  blurRadius: 10, offset: const Offset(4, 4)),
            ],
          ),
          child: Center(
              child: Icon(icon, color: color ?? dark, size: iconSize)),
        ),
      );

  // ── Small action tile ──
  Widget _actionTile({
    required Color        surface,
    required Color        accent,
    required IconData     icon,
    required String       label,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-2, -2)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.35),
                  blurRadius: 8, offset: const Offset(2, 2)),
            ],
          ),
          child: Column(children: [
            Icon(icon, color: accent, size: 20),
            const SizedBox(height: 4),
            Text(label,
                style: GoogleFonts.lexend(
                    color: accent, fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}