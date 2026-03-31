import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:beatrhyz/utils/gradient_palette.dart';

class NowPlayingPage extends ConsumerStatefulWidget {
  const NowPlayingPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.player,
    required this.playerReady,
    required this.songGradient,
    this.songTitle = 'Neelothi',
    this.songArtist = 'Sooraj Santhosh • Sirai',
    this.audioAsset = 'android/assets/music/audio.mp3',
    this.albumArt = 'android/assets/neelothi.png',
    this.autoPlay = false,
    this.isDark = false,
    this.onNext,
    this.onPrev,
  });
  final Color surface, dark, muted, accent;
  final AudioPlayer player;
  final bool playerReady;
  final bool autoPlay;
  final bool isDark;
  final GradientEntry songGradient;
  final String songTitle, songArtist, audioAsset, albumArt;
  final VoidCallback? onNext;
  final VoidCallback? onPrev;

  @override
  ConsumerState<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<NowPlayingPage>
    with SingleTickerProviderStateMixin {
  // _isFav driven by FavouritesProvider — no local state needed
  bool _isShuffle = false;
  bool _isRepeat = false;

  late AnimationController _rotateCtrl;

  double _swipeOffset = 0;
  bool _swiping = false;

  String _lastAutoPlayedAsset = '';

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    widget.player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {});
      if (state.playing) {
        _rotateCtrl.repeat();
      } else {
        _rotateCtrl.stop();
      }
    });

    if (widget.player.playing) _rotateCtrl.repeat();

    // Track recently played on first open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(recentlyPlayedProvider)
          .add(
            SongItem(
              title: widget.songTitle,
              artist: widget.songArtist,
              audioAsset: widget.audioAsset,
              albumArt: widget.albumArt,
            ),
          );
    });

    // Auto play only if song was tapped
    if (widget.autoPlay && widget.playerReady && !widget.player.playing) {
      _lastAutoPlayedAsset = widget.audioAsset;
      widget.player.play();
    }
  }

  @override
  void didUpdateWidget(NowPlayingPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    final songChanged = oldWidget.audioAsset != widget.audioAsset;
    final justGotReady = !oldWidget.playerReady && widget.playerReady;

    if (songChanged) {
      setState(() {
        _swipeOffset = 0;
        _swiping = false;
      });
      // Add to recently played
      if (mounted) {
        ref
            .read(recentlyPlayedProvider)
            .add(
              SongItem(
                title: widget.songTitle,
                artist: widget.songArtist,
                audioAsset: widget.audioAsset,
                albumArt: widget.albumArt,
              ),
            );
      }
    }

    // Only auto play if autoPlay flag is true (song was tapped)
    if (!widget.autoPlay) return;

    if ((justGotReady || songChanged) &&
        widget.playerReady &&
        !widget.player.playing &&
        _lastAutoPlayedAsset != widget.audioAsset) {
      _lastAutoPlayedAsset = widget.audioAsset;
      widget.player.play();
    }
  }

  @override
  void dispose() {
    _rotateCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(Duration? d) {
    if (d == null) return '0:00';
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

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
    await widget.player.setLoopMode(_isRepeat ? LoopMode.one : LoopMode.off);
  }

  void _onSwipeUpdate(DragUpdateDetails d) {
    setState(() {
      _swipeOffset += d.delta.dx;
      _swiping = true;
    });
  }

  void _onSwipeEnd(DragEndDetails d) {
    const threshold = 80.0;
    if (_swipeOffset < -threshold && widget.onNext != null) {
      setState(() {
        _swipeOffset = 0;
        _swiping = false;
      });
      widget.onNext!();
    } else if (_swipeOffset > threshold && widget.onPrev != null) {
      setState(() {
        _swipeOffset = 0;
        _swiping = false;
      });
      widget.onPrev!();
    } else {
      setState(() {
        _swipeOffset = 0;
        _swiping = false;
      });
    }
  }

  LinearGradient _tintGrad(GradientEntry g) {
    if (widget.isDark) {
      // Dark mode: subtle dark surface, no white
      return LinearGradient(
        colors: [const Color(0xFF1C1C28), const Color(0xFF1C1C28)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return LinearGradient(
      colors: [
        g.gradient.colors.first.withOpacity(0.45),
        g.gradient.colors.first.withOpacity(0.15),
        Colors.white.withOpacity(0.70),
      ],
      stops: const [0.0, 0.35, 1.0],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  List<BoxShadow> _shadow(GradientEntry g) {
    if (widget.isDark) return [];
    return [
      BoxShadow(
        color: Colors.white.withOpacity(0.85),
        blurRadius: 8,
        offset: const Offset(-3, -3),
      ),
      BoxShadow(
        color: g.shadowColor.withOpacity(0.16),
        blurRadius: 8,
        offset: const Offset(3, 3),
      ),
    ];
  }

  Border _border(GradientEntry g) => Border.all(
    color: widget.isDark
        ? Colors.white.withOpacity(0.06)
        : g.accentColor.withOpacity(0.22),
    width: 1.0,
  );

  Border _borderFilled(GradientEntry g) => Border.all(
    color: g.accentColor.withOpacity(widget.isDark ? 0.80 : 0.55),
    width: 1.2,
  );

  Widget _albumArtWidget(GradientEntry g) {
    final isNetwork = widget.albumArt.startsWith('http');

    Widget fallback = Center(
      child: AnimatedBuilder(
        animation: _rotateCtrl,
        builder: (_, child) => Transform.rotate(
          angle: _rotateCtrl.value * 2 * 3.14159,
          child: child,
        ),
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: g.accentColor.withOpacity(0.12),
            boxShadow: [
              BoxShadow(
                color: g.accentColor.withOpacity(0.20),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(Icons.music_note_rounded, color: g.accentColor, size: 46),
        ),
      ),
    );

    if (isNetwork) {
      return Image.network(
        widget.albumArt,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : Container(
                color: widget.surface,
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: g.accentColor,
                  ),
                ),
              ),
        errorBuilder: (_, __, ___) =>
            Container(color: widget.surface, child: fallback),
      );
    }

    return Image.asset(
      widget.albumArt,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Container(color: widget.surface, child: fallback),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.songGradient;
    final surface = widget.surface;
    final muted = widget.muted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 100),
      child: Column(
        children: [
          GestureDetector(
            onHorizontalDragUpdate: _onSwipeUpdate,
            onHorizontalDragEnd: _onSwipeEnd,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              transform: Matrix4.translationValues(
                _swiping ? _swipeOffset.clamp(-60.0, 60.0) : 0,
                0,
                0,
              ),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: _tintGrad(g),
                borderRadius: BorderRadius.circular(24),
                border: _border(g),
                boxShadow: _shadow(g),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: 330,
                    decoration: BoxDecoration(
                      color: widget.isDark ? const Color(0xFF12121A) : surface,
                      borderRadius: BorderRadius.circular(16),
                      border: _border(g),
                      boxShadow: widget.isDark
                          ? []
                          : [
                              BoxShadow(
                                color: g.shadowColor.withOpacity(0.18),
                                blurRadius: 6,
                                offset: const Offset(2, 3),
                              ),
                            ],
                    ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: double.infinity,
                            height: double.infinity,
                            child: _albumArtWidget(g),
                          ),
                        ),
                        if (_swiping) ...[
                          if (_swipeOffset < -20 && widget.onNext != null)
                            Positioned(
                              right: 14,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.35),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          if (_swipeOffset > 20 && widget.onPrev != null)
                            Positioned(
                              left: 14,
                              top: 0,
                              bottom: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.35),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_ios_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.songArtist,
                              style: GoogleFonts.lexend(
                                color: g.accentColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.songTitle,
                              style: GoogleFonts.lexend(
                                color: g.textColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Consumer(
                        builder: (ctx, ref, _) {
                          final favs = ref.watch(favouritesProvider);
                          final isFav = favs.isFav(widget.songTitle);
                          return GestureDetector(
                            onTap: () => ref
                                .read(favouritesProvider)
                                .toggle(
                                  SongItem(
                                    title: widget.songTitle,
                                    artist: widget.songArtist,
                                    audioAsset: widget.audioAsset,
                                    albumArt: widget.albumArt,
                                  ),
                                ),
                            child: Icon(
                              isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: isFav ? g.accentColor : muted,
                              size: 24,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: _tintGrad(g),
              borderRadius: BorderRadius.circular(14),
              border: _border(g),
              boxShadow: _shadow(g),
            ),
            child: !widget.playerReady
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: g.accentColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Preparing audio...',
                        style: GoogleFonts.lexend(color: muted, fontSize: 12),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StreamBuilder<Duration>(
                        stream: widget.player.positionStream,
                        builder: (_, snap) => Text(
                          _formatDuration(snap.data),
                          style: GoogleFonts.lexend(
                            color: g.accentColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _toggleShuffle,
                        child: Icon(
                          Icons.shuffle_rounded,
                          color: _isShuffle ? g.accentColor : muted,
                          size: 22,
                        ),
                      ),
                      GestureDetector(
                        onTap: _toggleRepeat,
                        child: Icon(
                          Icons.repeat_rounded,
                          color: _isRepeat ? g.accentColor : muted,
                          size: 22,
                        ),
                      ),
                      StreamBuilder<Duration?>(
                        stream: widget.player.durationStream,
                        builder: (_, snap) => Text(
                          _formatDuration(snap.data),
                          style: GoogleFonts.lexend(
                            color: g.accentColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              gradient: _tintGrad(g),
              borderRadius: BorderRadius.circular(14),
              border: _border(g),
              boxShadow: _shadow(g),
            ),
            child: StreamBuilder<Duration>(
              stream: widget.player.positionStream,
              builder: (_, posSnap) => StreamBuilder<Duration?>(
                stream: widget.player.durationStream,
                builder: (_, durSnap) {
                  final pos = posSnap.data ?? Duration.zero;
                  final dur = durSnap.data ?? Duration.zero;
                  final val = dur.inMilliseconds > 0
                      ? (pos.inMilliseconds / dur.inMilliseconds).clamp(
                          0.0,
                          1.0,
                        )
                      : 0.0;
                  return SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: g.accentColor,
                      inactiveTrackColor: g.accentColor.withOpacity(0.18),
                      thumbColor: g.accentColor,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: SliderComponentShape.noOverlay,
                      trackHeight: 5,
                    ),
                    child: Slider(
                      value: val,
                      onChanged: widget.playerReady
                          ? (v) => widget.player.seek(
                              Duration(
                                milliseconds: (v * dur.inMilliseconds).round(),
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _bigCtrlBtn(
                  g: g,
                  icon: Icons.skip_previous_rounded,
                  onTap: () => widget.player.seek(Duration.zero),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: StreamBuilder<PlayerState>(
                  stream: widget.player.playerStateStream,
                  builder: (_, snap) {
                    final playing = snap.data?.playing ?? false;
                    return !widget.playerReady
                        ? _bigCtrlBtn(
                            g: g,
                            icon: Icons.hourglass_empty_rounded,
                            color: muted,
                            onTap: () {},
                          )
                        : _bigCtrlBtn(
                            g: g,
                            icon: playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            onTap: _togglePlayPause,
                            isFilled: true,
                            iconSize: 34,
                          );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _bigCtrlBtn(
                  g: g,
                  icon: Icons.skip_next_rounded,
                  onTap: () => widget.player.seek(
                    widget.player.duration ?? Duration.zero,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bigCtrlBtn({
    required GradientEntry g,
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
    double iconSize = 26,
    bool isFilled = false,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: isFilled
            ? LinearGradient(
                colors: [g.accentColor, g.shadowColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : _tintGrad(g),
        borderRadius: BorderRadius.circular(18),
        border: isFilled ? _borderFilled(g) : _border(g),
        boxShadow: widget.isDark
            ? []
            : isFilled
            ? [
                BoxShadow(
                  color: g.shadowColor.withOpacity(0.38),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : _shadow(g),
      ),
      child: Center(
        child: Icon(
          icon,
          color: isFilled ? Colors.white : (color ?? g.accentColor),
          size: iconSize,
        ),
      ),
    ),
  );
}
