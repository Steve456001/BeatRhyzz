import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
    required this.onSongTap,
  });
  final Color surface, dark, muted, accent;
  final void Function(Map<String, String> song) onSongTap;

  static const List<Map<String, String>> _songs = [
    {
      'title'      : 'Kannaana Kanney',
      'artist'     : 'Sid Sriram',
      'audioAsset' : 'android/assets/music/kannane.mp3',
      'albumArt'   : 'android/assets/kannane.png',
    },
    {
      'title'      : 'Rowdy Baby',
      'artist'     : 'Dhanush, Dhee',
      'audioAsset' : 'android/assets/music/rowdy baby.mp3',
      'albumArt'   : 'android/assets/rowdy baby.png',
    },
    {
      'title'      : 'Katchi Sera',
      'artist'     : 'Sai Abi',
      'audioAsset' : 'android/assets/music/katchi sera.mp3',
      'albumArt'   : 'android/assets/katchi sera.png',
    },
    {
      'title'      : 'My Baby Love',
      'artist'     : 'Vijay',
      'audioAsset' : 'android/assets/music/with love.mp3',
      'albumArt'   : 'android/assets/with love.png',
    },
  ];

  static const List<Map<String, String>> _featured = [
    {
      'title': 'Neelothi', 'artist': 'Sooraj Santhosh', 'genre': 'Tamil Melody',
      'audioAsset': 'android/assets/music/audio.mp3',
      'albumArt'  : 'android/assets/neelothi.png',
    },
    {
      'title': 'Kannaana Kanney', 'artist': 'Sid Sriram', 'genre': 'Melody',
      'audioAsset': 'android/assets/music/kannane.mp3',
      'albumArt'  : 'android/assets/kannane.png',
    },
    {
      'title': 'Katchi Sera', 'artist': 'Sai Abi', 'genre': 'Indie',
      'audioAsset': 'android/assets/music/katchi sera.mp3',
      'albumArt'  : 'android/assets/katchi sera.png',
    },
  ];

  // ── Per-song trending card gradients — each song has its own vibe ──
  static const List<LinearGradient> _trendingGrads = [
    // Kannaana Kanney — warm golden rose
    LinearGradient(
      colors: [Color(0xFFFFF8F0), Color(0xFFFFF0E0), Color(0xFFFFE4C8)],
      stops : [0.0, 0.5, 1.0],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
    // Rowdy Baby — vibrant coral pink
    LinearGradient(
      colors: [Color(0xFFFFF0F4), Color(0xFFFFE0EA), Color(0xFFFFCCDA)],
      stops : [0.0, 0.5, 1.0],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
    // Katchi Sera — fresh citrus orange
    LinearGradient(
      colors: [Color(0xFFFFF5EE), Color(0xFFFFEBDC), Color(0xFFFFD8C0)],
      stops : [0.0, 0.5, 1.0],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
    // My Baby Love — soft lavender purple
    LinearGradient(
      colors: [Color(0xFFF5F0FF), Color(0xFFEDE0FF), Color(0xFFDDCCFF)],
      stops : [0.0, 0.5, 1.0],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
  ];

  // ── Per-song play button accent colors ──
  static const List<Color> _trendingAccents = [
    Color(0xFFE8903A), // golden orange
    Color(0xFFE0446A), // hot pink
    Color(0xFFE86830), // citrus orange
    Color(0xFF7B52D4), // deep purple
  ];

  // ── Per-song icon tint colors for album art shadow ──
  static const List<Color> _trendingShadowColors = [
    Color(0xFFE8903A),
    Color(0xFFE0446A),
    Color(0xFFE86830),
    Color(0xFF7B52D4),
  ];

  // ── Featured card gradients ──
  static const List<LinearGradient> _featuredGrads = [
    // Neelothi — deep ocean blue
    LinearGradient(
      colors: [Color(0xFF1A1A4E), Color(0xFF2D2D8E), Color(0xFF4444BB)],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
    // Kannaana Kanney — warm sunset amber
    LinearGradient(
      colors: [Color(0xFF4A2000), Color(0xFF8B4A00), Color(0xFFCC7A00)],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
    // Katchi Sera — forest emerald
    LinearGradient(
      colors: [Color(0xFF003A20), Color(0xFF005C30), Color(0xFF008040)],
      begin : Alignment.topLeft,
      end   : Alignment.bottomRight,
    ),
  ];

  // ── Mood chip gradients ──
  static const List<LinearGradient> _moodGrads = [
    // Chill — cool blue night
    LinearGradient(colors: [Color(0xFFE8EEFF), Color(0xFFD0DAFF)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    // Hype — fiery orange
    LinearGradient(colors: [Color(0xFFFFEFE8), Color(0xFFFFDDD0)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    // Sad — soft violet
    LinearGradient(colors: [Color(0xFFF0E8FF), Color(0xFFE4D4FF)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    // Happy — warm sunny yellow
    LinearGradient(colors: [Color(0xFFFFFCE8), Color(0xFFFFF4CC)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    // Focus — fresh mint green
    LinearGradient(colors: [Color(0xFFE8FFF4), Color(0xFFD0FFE8)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    // Sleep — muted slate blue
    LinearGradient(colors: [Color(0xFFEEF0F4), Color(0xFFE0E4EC)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Featured ──
        Text('Featured',
            style: GoogleFonts.lexend(
                color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        SizedBox(
          height: 160,
          child: ListView.separated(
            scrollDirection : Axis.horizontal,
            itemCount       : _featured.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder     : (_, i) {
              final s = _featured[i];
              return GestureDetector(
                onTap: () => onSongTap(s),
                child: _featuredCard(
                  s['title']!,
                  s['artist']!,
                  s['genre']!,
                  s['albumArt']!,
                  _featuredGrads[i % _featuredGrads.length],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 22),

        // ── Trending ──
        Row(children: [
          Text('Trending Now',
              style: GoogleFonts.lexend(
                  color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text('See all',
              style: GoogleFonts.lexend(
                  color: accent, fontSize: 12, fontWeight: FontWeight.w500)),
        ]),
        const SizedBox(height: 10),
        ..._songs.asMap().entries.map((e) => GestureDetector(
          onTap: () => onSongTap(e.value),
          child: _trendingTile(
            e.value['title']!,
            e.value['artist']!,
            e.value['albumArt']!,
            _trendingGrads[e.key % _trendingGrads.length],
            _trendingAccents[e.key % _trendingAccents.length],
            _trendingShadowColors[e.key % _trendingShadowColors.length],
          ),
        )),

        const SizedBox(height: 22),

        // ── Moods ──
        Text('Browse by Mood',
            style: GoogleFonts.lexend(
                color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap       : true,
          physics          : const NeverScrollableScrollPhysics(),
          crossAxisCount   : 3,
          crossAxisSpacing : 10,
          mainAxisSpacing  : 10,
          childAspectRatio : 1.6,
          children: [
            _moodChip('Chill',  Icons.nights_stay_rounded,         const Color(0xFF5E8BFF), _moodGrads[0]),
            _moodChip('Hype',   Icons.bolt_rounded,                const Color(0xFFFF7043), _moodGrads[1]),
            _moodChip('Sad',    Icons.water_drop_rounded,          const Color(0xFF9B6BFF), _moodGrads[2]),
            _moodChip('Happy',  Icons.wb_sunny_rounded,            const Color(0xFFFFB347), _moodGrads[3]),
            _moodChip('Focus',  Icons.center_focus_strong_rounded, const Color(0xFF2E9E75), _moodGrads[4]),
            _moodChip('Sleep',  Icons.bedtime_rounded,             const Color(0xFF78909C), _moodGrads[5]),
          ],
        ),
      ]),
    );
  }

  // ── Featured Card — dark gradient bg, white text ──
  Widget _featuredCard(
    String title,
    String artist,
    String genre,
    String albumArt,
    LinearGradient grad,
  ) =>
      Container(
        width: 140,
        decoration: BoxDecoration(
          gradient    : grad,
          borderRadius: BorderRadius.circular(18),
          boxShadow   : [
            BoxShadow(
              color     : grad.colors.last.withOpacity(0.45),
              blurRadius: 16,
              offset    : const Offset(0, 6),
            ),
            BoxShadow(
              color     : grad.colors.first.withOpacity(0.20),
              blurRadius: 8,
              offset    : const Offset(-3, -3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Album art with glowing border ──
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient    : LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.50),
                    Colors.white.withOpacity(0.10),
                  ],
                  begin: Alignment.topLeft,
                  end  : Alignment.bottomRight,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(albumArt,
                    width: 46, height: 46, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                          color       : Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.music_note_rounded,
                          color: Colors.white60, size: 22),
                    )),
              ),
            ),
            const Spacer(),
            Text(title,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lexend(
                    color     : Colors.white,
                    fontSize  : 13,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(artist,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lexend(
                    color   : Colors.white60,
                    fontSize: 11)),
            const SizedBox(height: 6),
            // ── Genre tag — frosted glass pill ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color       : Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
                border      : Border.all(
                    color: Colors.white.withOpacity(0.25), width: 0.8),
              ),
              child: Text(genre,
                  style: GoogleFonts.lexend(
                      color     : Colors.white,
                      fontSize  : 9,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      );

  // ── Trending Tile — per-song gradient bg + colored play button ──
  Widget _trendingTile(
    String         title,
    String         artist,
    String         albumArt,
    LinearGradient grad,
    Color          accentColor,
    Color          shadowColor,
  ) =>
      Container(
        margin    : const EdgeInsets.only(bottom: 12),
        padding   : const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient    : grad,
          borderRadius: BorderRadius.circular(20),
          boxShadow   : [
            // ── Top-left light (neumorphic) ──
            BoxShadow(
              color     : Colors.white.withOpacity(0.90),
              blurRadius: 12,
              offset    : const Offset(-4, -4),
            ),
            // ── Bottom-right dark ──
            BoxShadow(
              color     : shadowColor.withOpacity(0.22),
              blurRadius: 12,
              offset    : const Offset(4, 4),
            ),
            // ── Color glow from accent ──
            BoxShadow(
              color     : shadowColor.withOpacity(0.12),
              blurRadius: 20,
              offset    : const Offset(0, 6),
            ),
          ],
        ),
        child: Row(children: [

          // ── Album art — floating with color shadow ──
          Container(
            width : 54, height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow   : [
                BoxShadow(
                  color     : shadowColor.withOpacity(0.30),
                  blurRadius: 10,
                  offset    : const Offset(2, 4),
                ),
                BoxShadow(
                  color     : Colors.white.withOpacity(0.80),
                  blurRadius: 6,
                  offset    : const Offset(-2, -2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(albumArt, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      color       : accentColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.music_note_rounded,
                        color: accentColor, size: 26),
                  )),
            ),
          ),

          const SizedBox(width: 14),

          // ── Song info ──
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: GoogleFonts.lexend(
                      color     : const Color(0xFF1E1E2E),
                      fontSize  : 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(artist,
                  style: GoogleFonts.lexend(
                      color   : accentColor.withOpacity(0.75),
                      fontSize: 12,
                      fontWeight: FontWeight.w500)),
            ]),
          ),

          // ── Play button — gradient circle with color glow ──
          Container(
            width : 44, height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accentColor,
                  accentColor.withOpacity(0.75),
                ],
                begin: Alignment.topLeft,
                end  : Alignment.bottomRight,
              ),
              shape    : BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color     : accentColor.withOpacity(0.45),
                  blurRadius: 12,
                  offset    : const Offset(0, 4),
                ),
                BoxShadow(
                  color     : accentColor.withOpacity(0.20),
                  blurRadius: 6,
                  offset    : const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.play_arrow_rounded,
                color: Colors.white, size: 26),
          ),
        ]),
      );

  // ── Mood Chip — gradient bg with color icon ──
  Widget _moodChip(
    String          label,
    IconData        icon,
    Color           color,
    LinearGradient  grad,
  ) =>
      Container(
        decoration: BoxDecoration(
          gradient    : grad,
          borderRadius: BorderRadius.circular(14),
          boxShadow   : [
            BoxShadow(
                color     : Colors.white.withOpacity(0.90),
                blurRadius: 8,
                offset    : const Offset(-2, -2)),
            BoxShadow(
                color     : color.withOpacity(0.20),
                blurRadius: 8,
                offset    : const Offset(2, 2)),
            BoxShadow(
                color     : color.withOpacity(0.12),
                blurRadius: 14,
                offset    : const Offset(0, 3)),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          // ── Icon in small tinted bg ──
          Container(
            width : 28, height: 28,
            decoration: BoxDecoration(
              color : color.withOpacity(0.14),
              shape : BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: GoogleFonts.lexend(
                  color     : const Color(0xFF2C2C3E),
                  fontSize  : 12,
                  fontWeight: FontWeight.w600)),
        ]),
      );
}