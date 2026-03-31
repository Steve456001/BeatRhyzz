import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:beatrhyz/core/app_config.dart';
import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:http/http.dart' as http;
import 'package:beatrhyz/utils/gradient_palette.dart';
import 'package:beatrhyz/features/artist/presentation/screens/artist_page.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnlineSong {
  final String title;
  final String artist;
  final String audioUrl;
  final String albumArt;
  final String genre;
  final String language;

  const OnlineSong({
    required this.title,
    required this.artist,
    required this.audioUrl,
    required this.albumArt,
    required this.genre,
    this.language = '',
  });

  Map<String, String> toSongMap() => {
    'title': title,
    'artist': artist,
    'audioAsset': audioUrl,
    'albumArt': albumArt,
    'language': language,
  };

  static OnlineSong? fromJson(
    Map<String, dynamic> json, {
    String genre = 'Tamil',
  }) {
    try {
      final artists = (json['artists']?['primary'] as List<dynamic>? ?? [])
          .map((a) => a['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .take(2)
          .join(', ');

      final downloadUrls = json['downloadUrl'] as List<dynamic>? ?? [];
      String audioUrl = '';
      for (final q in ['320kbps', '160kbps', '96kbps']) {
        final match = downloadUrls.firstWhere(
          (u) => u['quality'] == q,
          orElse: () => null,
        );
        if (match != null && (match['url'] as String?)?.isNotEmpty == true) {
          audioUrl = match['url'] as String;
          break;
        }
      }
      if (audioUrl.isEmpty) return null;

      final imageList = json['image'] as List<dynamic>? ?? [];
      String albumArt = '';
      for (final q in ['500x500', '150x150', '50x50']) {
        final match = imageList.firstWhere(
          (u) => u['quality'] == q,
          orElse: () => null,
        );
        if (match != null && (match['url'] as String?)?.isNotEmpty == true) {
          albumArt = match['url'] as String;
          break;
        }
      }

      final rawLang = (json['language'] as String? ?? '').toLowerCase().trim();
      final language = _normaliseLanguage(rawLang);

      return OnlineSong(
        title: _decode(json['name'] as String? ?? 'Unknown'),
        artist: artists.isNotEmpty ? _decode(artists) : 'Unknown',
        audioUrl: audioUrl,
        albumArt: albumArt,
        genre: genre,
        language: language,
      );
    } catch (_) {
      return null;
    }
  }

  static String _normaliseLanguage(String raw) {
    if (raw.contains('tamil')) return 'Tamil';
    if (raw.contains('hindi')) return 'Hindi';
    if (raw.contains('telugu')) return 'Telugu';
    if (raw.contains('kannada')) return 'Kannada';
    if (raw.contains('malayal')) return 'Malayalam';
    if (raw.contains('english')) return 'English';
    if (raw.contains('punjabi')) return 'Punjabi';
    if (raw.contains('bengali')) return 'Bengali';
    if (raw.contains('marathi')) return 'Marathi';
    if (raw.isEmpty) return 'Other';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  static String _decode(String s) => s
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&apos;', "'");
}

class _SaavnApi {
  static Future<List<OnlineSong>> search(
    String query, {
    int limit = 10,
    String genre = 'Tamil',
  }) async {
    try {
      final uri = AppConfig.jiosaavnSearchSongsUri({
        'query': query,
        'limit': '$limit',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final results = body['data']?['results'] as List<dynamic>? ?? [];
      return results
          .map(
            (j) => OnlineSong.fromJson(j as Map<String, dynamic>, genre: genre),
          )
          .whereType<OnlineSong>()
          .toList();
    } catch (e) {
      debugPrint('❌ [SaavnApi] search("$query") failed: $e');
      return [];
    }
  }
}

enum _ResultType { artist, song }

class _SearchResult {
  final _ResultType type;
  final String label;
  final String? sublabel;
  final String? albumArt;
  final List<OnlineSong>? artistSongs;
  final OnlineSong? song;

  const _SearchResult({
    required this.type,
    required this.label,
    this.sublabel,
    this.albumArt,
    this.artistSongs,
    this.song,
  });
}

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.onSongTap,
    required this.player,
    required this.currentAsset,
    this.isDark = false,
    this.searchFocusNode,
    this.onQueueSet,
    this.onArtistSongTap,
  });

  final Color surface, dark, muted, accent;
  final bool isDark;
  final void Function(Map<String, String> song, GradientEntry grad) onSongTap;
  final void Function(
    Map<String, String> song,
    GradientEntry grad,
    List<Map<String, String>> queue,
    List<GradientEntry> queueGrads,
  )?
  onArtistSongTap;
  final void Function(List<Map<String, String>>, List<GradientEntry>, int)?
  onQueueSet;
  final AudioPlayer player;
  final String currentAsset;
  final FocusNode? searchFocusNode;

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  late final List<GradientEntry> _gradients;
  late final FocusNode _searchFocus;

  List<OnlineSong> _trending = [];
  List<OnlineSong> _featured = [];
  bool _loadingTrending = true;
  bool _loadingFeatured = true;

  final TextEditingController _searchCtrl = TextEditingController();
  List<_SearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _searchLoading = false;
  Timer? _debounce;

  final Set<String> _expandedArtists = {};
  final Random _random = Random();

  static const List<String> _trendingQueries = [
    'tamil hits 2024',
    'tamil latest songs',
    'tamil chartbusters',
    'tamil top 50',
    'kollywood trending songs',
    'tamil love hits',
    'tamil kuthu songs',
    'tamil melody hits',
    'tamil mass songs',
    'tamil viral songs',
    'anirudh tamil hits',
    'yuvan hits tamil',
    'harris jayaraj hits',
  ];

  static const List<Map<String, dynamic>> _moods = [
    {
      'label': 'Chill',
      'icon': Icons.nights_stay_rounded,
      'color': Color(0xFF5E8BFF),
      'query': 'tamil chill songs',
    },
    {
      'label': 'Hype',
      'icon': Icons.bolt_rounded,
      'color': Color(0xFFFF7043),
      'query': 'tamil hype dance hits',
    },
    {
      'label': 'Sad',
      'icon': Icons.water_drop_rounded,
      'color': Color(0xFF9B6BFF),
      'query': 'tamil sad melody',
    },
    {
      'label': 'Happy',
      'icon': Icons.wb_sunny_rounded,
      'color': Color(0xFFFFB347),
      'query': 'tamil happy peppy songs',
    },
    {
      'label': 'Focus',
      'icon': Icons.center_focus_strong_rounded,
      'color': Color(0xFF2E9E75),
      'query': 'lofi instrumental focus',
    },
    {
      'label': 'Sleep',
      'icon': Icons.bedtime_rounded,
      'color': Color(0xFF78909C),
      'query': 'tamil lullaby sleep songs',
    },
  ];

  @override
  void initState() {
    super.initState();
    _gradients = GradientPalette.session;
    _searchFocus = widget.searchFocusNode ?? FocusNode();
    _fetchAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    if (widget.searchFocusNode == null) _searchFocus.dispose();
    super.dispose();
  }

  // ── Dark-aware neu shadows ──
  List<BoxShadow> _neuShadow({double blur = 8, double offset = 3}) {
    if (widget.isDark) return [];
    return [
      BoxShadow(
        color: Colors.white.withOpacity(0.90),
        blurRadius: blur,
        offset: Offset(-offset, -offset),
      ),
      BoxShadow(
        color: const Color(0xFFA8A8B8).withOpacity(0.30),
        blurRadius: blur,
        offset: Offset(offset, offset),
      ),
    ];
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
        _searchLoading = false;
        _expandedArtists.clear();
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _searchLoading = true;
    });
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final both = await Future.wait([
        _SaavnApi.search(q, limit: 50),
        _SaavnApi.search('$q songs', limit: 50),
      ]);

      final seen = <String>{};
      final all = <OnlineSong>[];
      for (final list in both) {
        for (final s in list) {
          if (seen.add(s.audioUrl)) all.add(s);
        }
      }

      final qLower = q.toLowerCase();
      final Map<String, List<OnlineSong>> artistGroups = {};
      final List<OnlineSong> otherSongs = [];

      for (final song in all) {
        final artistLower = song.artist.toLowerCase();
        if (artistLower.contains(qLower)) {
          final parts = song.artist.split(', ');
          final matchingArtist = parts.firstWhere(
            (p) => p.toLowerCase().contains(qLower),
            orElse: () => song.artist,
          );
          artistGroups.putIfAbsent(matchingArtist, () => []).add(song);
        } else {
          otherSongs.add(song);
        }
      }

      final results = <_SearchResult>[];
      artistGroups.forEach((artist, songs) {
        results.add(
          _SearchResult(
            type: _ResultType.artist,
            label: artist,
            albumArt: songs.first.albumArt,
            artistSongs: songs,
          ),
        );
      });
      for (final s in otherSongs) {
        results.add(
          _SearchResult(
            type: _ResultType.song,
            label: s.title,
            sublabel: s.artist,
            albumArt: s.albumArt,
            song: s,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searchLoading = false;
      });
    });
  }

  Future<void> _fetchAll() async {
    final queries = List<String>.from(_trendingQueries)..shuffle(_random);
    final selected = queries.take(3).toList();

    final results = await Future.wait([
      ...selected.map((q) => _SaavnApi.search(q, limit: 12, genre: 'Tamil')),
      _SaavnApi.search('tamil featured melody', limit: 3, genre: 'Melody'),
    ]);

    final seen = <String>{};
    final mixedTrending = <OnlineSong>[];
    for (final list in results.take(selected.length)) {
      for (final s in list) {
        if (seen.add(s.audioUrl)) {
          mixedTrending.add(s);
        }
      }
    }

    mixedTrending.shuffle(_random);
    final finalTrending = mixedTrending.take(8).toList();

    final featured = results.last;

    if (!mounted) return;
    setState(() {
      _trending = finalTrending;
      _featured = featured;
      _loadingTrending = false;
      _loadingFeatured = false;
    });
    if (_trending.isNotEmpty) {
      widget.onQueueSet?.call(
        _trending.map((s) => s.toSongMap()).toList(),
        _trending
            .asMap()
            .entries
            .map((e) => GradientPalette.pick(_gradients, e.key))
            .toList(),
        0,
      );
    }
  }

  Border _border(GradientEntry g) =>
      Border.all(color: g.accentColor.withOpacity(0.22), width: 1.0);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: widget.accent,
      onRefresh: () async {
        setState(() {
          _loadingTrending = true;
          _loadingFeatured = true;
          _trending = [];
          _featured = [];
        });
        await _fetchAll();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Search Bar ──
            Container(
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: widget.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: _neuShadow(),
              ),
              child: TextField(
                controller: _searchCtrl,
                focusNode: _searchFocus,
                onChanged: _onSearchChanged,
                style: GoogleFonts.lexend(
                  color: widget.dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Search songs, artists...',
                  hintStyle: GoogleFonts.lexend(
                    color: widget.muted,
                    fontSize: 13,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: widget.muted,
                    size: 20,
                  ),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                          child: Icon(
                            Icons.close_rounded,
                            color: widget.muted,
                            size: 18,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),

            if (_isSearching) ...[
              Row(
                children: [
                  Text(
                    'Results',
                    style: GoogleFonts.lexend(
                      color: widget.dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (!_searchLoading)
                    Text(
                      '${_searchResults.length} results',
                      style: GoogleFonts.lexend(
                        color: widget.muted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_searchLoading)
                ..._skeletonTiles()
              else if (_searchResults.isEmpty)
                _emptyHint('No results for "${_searchCtrl.text}"')
              else
                ..._searchResults.asMap().entries.map((e) {
                  final r = e.value;
                  final grad = GradientPalette.pick(_gradients, e.key);
                  if (r.type == _ResultType.artist) {
                    return _artistFolder(r, grad, e.key);
                  } else {
                    return _trendingTile(song: r.song!, grad: grad);
                  }
                }),
            ] else ...[
              Text(
                'Featured',
                style: GoogleFonts.lexend(
                  color: widget.dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 160,
                child: _loadingFeatured
                    ? _horizontalSkeletons()
                    : _featured.isEmpty && _trending.isEmpty
                    ? _emptyHint('No featured songs')
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _featured.isNotEmpty
                            ? _featured.length
                            : _trending.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final s = _featured.isNotEmpty
                              ? _featured[i]
                              : _trending[i];
                          final grad = GradientPalette.pick(
                            _gradients,
                            _featured.isNotEmpty ? _trending.length + i : i,
                          );
                          return GestureDetector(
                            onTap: () => widget.onSongTap(s.toSongMap(), grad),
                            child: _featuredCard(s, grad),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 22),

              Row(
                children: [
                  Text(
                    'Trending Now',
                    style: GoogleFonts.lexend(
                      color: widget.dark,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'See all',
                    style: GoogleFonts.lexend(
                      color: widget.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (_loadingTrending)
                ..._skeletonTiles()
              else if (_trending.isEmpty)
                _emptyHint('Could not load songs. Pull to refresh.')
              else
                ..._trending.asMap().entries.map((e) {
                  final grad = GradientPalette.pick(_gradients, e.key);
                  return GestureDetector(
                    onTap: () {
                      widget.onQueueSet?.call(
                        _trending.map((s) => s.toSongMap()).toList(),
                        _trending
                            .asMap()
                            .entries
                            .map(
                              (en) => GradientPalette.pick(_gradients, en.key),
                            )
                            .toList(),
                        e.key,
                      );
                      widget.onSongTap(e.value.toSongMap(), grad);
                    },
                    child: _trendingTileNoTap(song: e.value, grad: grad),
                  );
                }),

              const SizedBox(height: 22),

              Text(
                'Browse by Mood',
                style: GoogleFonts.lexend(
                  color: widget.dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: _moods.asMap().entries.map((e) {
                  final grad = GradientPalette.pick(
                    _gradients,
                    _trending.length + _featured.length + e.key,
                  );
                  return _moodChip(
                    e.value['label'] as String,
                    e.value['icon'] as IconData,
                    e.value['color'] as Color,
                    e.value['query'] as String,
                    grad,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _artistFolder(_SearchResult r, GradientEntry g, int idx) {
    final songs = r.artistSongs ?? [];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: g.gradient,
        borderRadius: BorderRadius.circular(18),
        border: _border(g),
        boxShadow: _neuShadow(),
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ArtistPage(
                artistName: r.label,
                surface: widget.surface,
                dark: widget.dark,
                muted: widget.muted,
                accent: widget.accent,
                onSongTap:
                    widget.onArtistSongTap ??
                    (song, grad, queue, queueGrads) =>
                        widget.onSongTap(song, grad),
                player: widget.player,
                currentAsset: widget.currentAsset,
                heroArtwork: r.albumArt,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: _border(g),
                ),
                child: ClipOval(
                  child: r.albumArt?.isNotEmpty == true
                      ? Image.network(
                          r.albumArt!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _artCircle(g),
                        )
                      : _artCircle(g),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.label,
                      style: GoogleFonts.lexend(
                        color: g.textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${songs.length} songs',
                      style: GoogleFonts.lexend(
                        color: g.accentColor.withOpacity(0.75),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: g.accentColor,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _artCircle(GradientEntry g) => Container(
    color: g.accentColor.withOpacity(0.12),
    child: Icon(Icons.person_rounded, color: g.accentColor, size: 22),
  );

  Widget _featuredCard(OnlineSong s, GradientEntry g) => Container(
    width: 140,
    decoration: BoxDecoration(
      gradient: g.gradient,
      borderRadius: BorderRadius.circular(16),
      border: _border(g),
      boxShadow: _neuShadow(),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: s.albumArt.isNotEmpty
                ? Image.network(
                    s.albumArt,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, progress) =>
                        progress == null ? child : _artPlaceholder(g, size: 46),
                    errorBuilder: (_, __, ___) => _artPlaceholder(g, size: 46),
                  )
                : _artPlaceholder(g, size: 46),
          ),
          const Spacer(),
          Text(
            s.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.lexend(
              color: g.textColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.lexend(
              color: g.accentColor.withOpacity(0.80),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: g.accentColor.withOpacity(0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: g.accentColor.withOpacity(0.25),
                width: 0.8,
              ),
            ),
            child: Text(
              s.genre,
              style: GoogleFonts.lexend(
                color: g.accentColor,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _trendingTileNoTap({
    required OnlineSong song,
    required GradientEntry grad,
  }) {
    final g = grad;
    final isThisSong = song.audioUrl == widget.currentAsset;
    return GestureDetector(
      onLongPress: () => _showQuickActions(context, song, grad),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: g.gradient,
          borderRadius: BorderRadius.circular(18),
          border: _border(g),
          boxShadow: _neuShadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: _border(g),
                boxShadow: _neuShadow(blur: 6, offset: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: song.albumArt.isNotEmpty
                    ? Image.network(
                        song.albumArt,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) => progress == null
                            ? child
                            : _artPlaceholder(g, size: 44),
                        errorBuilder: (_, __, ___) =>
                            _artPlaceholder(g, size: 44),
                      )
                    : _artPlaceholder(g, size: 44),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: GoogleFonts.lexend(
                      color: g.textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    style: GoogleFonts.lexend(
                      color: g.accentColor.withOpacity(0.80),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            isThisSong
                ? StreamBuilder<bool>(
                    stream: widget.player.playingStream,
                    builder: (_, snap) {
                      final playing = snap.data ?? false;
                      return _playBtn(
                        g: g,
                        icon: playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        onTap: () => playing
                            ? widget.player.pause()
                            : widget.player.play(),
                      );
                    },
                  )
                : _playBtn(
                    g: g,
                    icon: Icons.play_arrow_rounded,
                    onTap: () => widget.onSongTap(song.toSongMap(), grad),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _trendingTile({
    required OnlineSong song,
    required GradientEntry grad,
  }) {
    final g = grad;
    final isThisSong = song.audioUrl == widget.currentAsset;
    return GestureDetector(
      onTap: () => widget.onSongTap(song.toSongMap(), grad),
      onLongPress: () => _showQuickActions(context, song, grad),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: g.gradient,
          borderRadius: BorderRadius.circular(18),
          border: _border(g),
          boxShadow: _neuShadow(),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: _border(g),
                boxShadow: _neuShadow(blur: 6, offset: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: song.albumArt.isNotEmpty
                    ? Image.network(
                        song.albumArt,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, progress) => progress == null
                            ? child
                            : _artPlaceholder(g, size: 44),
                        errorBuilder: (_, __, ___) =>
                            _artPlaceholder(g, size: 44),
                      )
                    : _artPlaceholder(g, size: 44),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: GoogleFonts.lexend(
                      color: g.textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    style: GoogleFonts.lexend(
                      color: g.accentColor.withOpacity(0.80),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            isThisSong
                ? StreamBuilder<bool>(
                    stream: widget.player.playingStream,
                    builder: (_, snap) {
                      final isPlaying = snap.data ?? false;
                      return _playBtn(
                        g: g,
                        icon: isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        onTap: () => isPlaying
                            ? widget.player.pause()
                            : widget.player.play(),
                      );
                    },
                  )
                : _playBtn(
                    g: g,
                    icon: Icons.play_arrow_rounded,
                    onTap: () => widget.onSongTap(song.toSongMap(), grad),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _moodChip(
    String label,
    IconData icon,
    Color iconColor,
    String query,
    GradientEntry g,
  ) => GestureDetector(
    onTap: () => _openMoodSheet(label, query, g),
    child: Container(
      decoration: BoxDecoration(
        gradient: g.gradient,
        borderRadius: BorderRadius.circular(12),
        border: _border(g),
        boxShadow: _neuShadow(blur: 6, offset: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.lexend(
              color: g.textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  void _showQuickActions(
    BuildContext context,
    OnlineSong song,
    GradientEntry grad,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC0C0CC),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Song info
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: song.albumArt.isNotEmpty
                        ? Image.network(
                            song.albumArt,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _artPlaceholder(grad, size: 44),
                          )
                        : _artPlaceholder(grad, size: 44),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lexend(
                            color: widget.dark,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lexend(
                            color: widget.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 8),
              // Add to Playlist
              ListTile(
                leading: Icon(Icons.playlist_add_rounded, color: widget.accent),
                title: Text(
                  'Add to Playlist',
                  style: GoogleFonts.lexend(
                    color: widget.dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showAddToPlaylist(context, song, grad);
                },
              ),
              // Play next
              ListTile(
                leading: Icon(
                  Icons.queue_play_next_rounded,
                  color: widget.accent,
                ),
                title: Text(
                  'Play Now',
                  style: GoogleFonts.lexend(
                    color: widget.dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  widget.onSongTap(song.toSongMap(), grad);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddToPlaylist(
    BuildContext ctx,
    OnlineSong song,
    GradientEntry grad,
  ) {
    // Import provider at runtime via context
    showModalBottomSheet(
      context: ctx,
      backgroundColor: widget.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return _AddToPlaylistSheet(
          song: song,
          grad: grad,
          surface: widget.surface,
          dark: widget.dark,
          muted: widget.muted,
          accent: widget.accent,
        );
      },
    );
  }

  void _openMoodSheet(String label, String query, GradientEntry headerGrad) {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MoodSongSheet(
        label: label,
        query: query,
        headerGrad: headerGrad,
        gradients: _gradients,
        onSongTap: (song, grad) {
          Navigator.pop(context);
          widget.onSongTap(song, grad);
        },
        player: widget.player,
        currentAsset: widget.currentAsset,
        dark: widget.dark,
        accent: widget.accent,
        border: _border,
      ),
    );
  }

  Widget _artPlaceholder(GradientEntry g, {double size = 46}) => Container(
    width: size,
    height: size,
    color: g.accentColor.withOpacity(0.12),
    child: Icon(
      Icons.music_note_rounded,
      color: g.accentColor,
      size: size * 0.48,
    ),
  );

  List<Widget> _skeletonTiles() => List.generate(
    4,
    (_) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      height: 62,
      decoration: BoxDecoration(
        color: widget.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const _ShimmerBox(),
    ),
  );

  Widget _horizontalSkeletons() => ListView.separated(
    scrollDirection: Axis.horizontal,
    itemCount: 3,
    separatorBuilder: (_, __) => const SizedBox(width: 12),
    itemBuilder: (_, __) => Container(
      width: 140,
      height: 160,
      decoration: BoxDecoration(
        color: widget.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const _ShimmerBox(),
    ),
  );

  Widget _emptyHint(String msg) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(
      child: Text(
        msg,
        style: GoogleFonts.lexend(color: widget.muted, fontSize: 13),
      ),
    ),
  );

  Widget _playBtn({
    required GradientEntry g,
    required IconData icon,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [g.accentColor, g.accentColor.withOpacity(0.72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        border: Border.all(color: g.accentColor.withOpacity(0.50), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: g.shadowColor.withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 17),
    ),
  );
}

// ── Add to Playlist bottom sheet ──
class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({
    required this.song,
    required this.grad,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
  });
  final OnlineSong song;
  final GradientEntry grad;
  final Color surface, dark, muted, accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = ref.watch(playlistsProvider);
    final playlists = provider.playlists;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.50,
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
                Icon(Icons.playlist_add_rounded, color: accent, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Add to Playlist',
                  style: GoogleFonts.lexend(
                    color: dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _showCreateDialog(context, provider);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'New',
                      style: GoogleFonts.lexend(
                        color: accent,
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
                      'No playlists. Tap New to create.',
                      style: GoogleFonts.lexend(color: muted, fontSize: 13),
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
                          provider.addSong(
                            i,
                            SongItem(
                              title: song.title,
                              artist: song.artist,
                              audioAsset: song.audioUrl,
                              albumArt: song.albumArt,
                            ),
                          );
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added to ${pl.name}',
                                style: GoogleFonts.lexend(color: Colors.white),
                              ),
                              backgroundColor: accent,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
                            color: surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: accent.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.queue_music_rounded,
                                  color: accent,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pl.name,
                                      style: GoogleFonts.lexend(
                                        color: dark,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${pl.songs.length} songs',
                                      style: GoogleFonts.lexend(
                                        color: muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.add_rounded, color: accent, size: 20),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog(BuildContext context, PlaylistsProvider provider) {
    final ctrl = TextEditingController();
    final songItem = SongItem(
      title: song.title,
      artist: song.artist,
      audioAsset: song.audioUrl,
      albumArt: song.albumArt,
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'New Playlist',
          style: GoogleFonts.lexend(color: dark, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: GoogleFonts.lexend(color: dark),
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: GoogleFonts.lexend(color: muted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent.withOpacity(0.40)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.lexend(color: muted)),
          ),
          TextButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                await provider.createPlaylist(name);
                final idx = provider.playlists.length - 1;
                await provider.addSong(idx, songItem);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(
              'Create & Add',
              style: GoogleFonts.lexend(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodSongSheet extends StatefulWidget {
  const _MoodSongSheet({
    required this.label,
    required this.query,
    required this.headerGrad,
    required this.gradients,
    required this.onSongTap,
    required this.player,
    required this.currentAsset,
    required this.dark,
    required this.accent,
    required this.border,
  });
  final String label, query;
  final GradientEntry headerGrad;
  final List<GradientEntry> gradients;
  final void Function(Map<String, String>, GradientEntry) onSongTap;
  final AudioPlayer player;
  final String currentAsset;
  final Color dark, accent;
  final Border Function(GradientEntry) border;

  @override
  State<_MoodSongSheet> createState() => _MoodSongSheetState();
}

class _MoodSongSheetState extends State<_MoodSongSheet> {
  List<OnlineSong> _songs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final songs = await _SaavnApi.search(widget.query, limit: 10);
    if (!mounted) return;
    setState(() {
      _songs = songs;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.60,
      maxChildSize: 0.90,
      minChildSize: 0.40,
      builder: (_, controller) => Column(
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
                Text(
                  widget.label,
                  style: GoogleFonts.lexend(
                    color: widget.dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${_songs.length} songs',
                  style: GoogleFonts.lexend(
                    color: widget.accent.withOpacity(0.60),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: widget.accent))
                : _songs.isEmpty
                ? Center(
                    child: Text(
                      'No songs found',
                      style: GoogleFonts.lexend(
                        color: widget.accent.withOpacity(0.60),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                    itemCount: _songs.length,
                    itemBuilder: (_, i) {
                      final s = _songs[i];
                      final grad = GradientPalette.pick(widget.gradients, i);
                      final g = grad;
                      final isThisSong = s.audioUrl == widget.currentAsset;
                      return GestureDetector(
                        onTap: () => widget.onSongTap(s.toSongMap(), grad),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            gradient: g.gradient,
                            borderRadius: BorderRadius.circular(18),
                            border: widget.border(g),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  border: widget.border(g),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: s.albumArt.isNotEmpty
                                      ? Image.network(
                                          s.albumArt,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                color: g.accentColor
                                                    .withOpacity(0.12),
                                                child: Icon(
                                                  Icons.music_note_rounded,
                                                  color: g.accentColor,
                                                  size: 20,
                                                ),
                                              ),
                                        )
                                      : Container(
                                          color: g.accentColor.withOpacity(
                                            0.12,
                                          ),
                                          child: Icon(
                                            Icons.music_note_rounded,
                                            color: g.accentColor,
                                            size: 20,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.lexend(
                                        color: g.textColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.artist,
                                      style: GoogleFonts.lexend(
                                        color: g.accentColor.withOpacity(0.80),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              isThisSong
                                  ? StreamBuilder<bool>(
                                      stream: widget.player.playingStream,
                                      builder: (_, snap) {
                                        final playing = snap.data ?? false;
                                        return _sheetPlayBtn(
                                          g,
                                          playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          () => playing
                                              ? widget.player.pause()
                                              : widget.player.play(),
                                        );
                                      },
                                    )
                                  : _sheetPlayBtn(
                                      g,
                                      Icons.play_arrow_rounded,
                                      () =>
                                          widget.onSongTap(s.toSongMap(), grad),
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
    );
  }

  Widget _sheetPlayBtn(GradientEntry g, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [g.accentColor, g.accentColor.withOpacity(0.72)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: g.accentColor.withOpacity(0.50),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: g.shadowColor.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 17),
        ),
      );
}

class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox();
  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Container(
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(_anim.value),
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}
