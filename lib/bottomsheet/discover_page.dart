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
                child: _featuredCard(s['title']!, s['artist']!, s['genre']!, s['albumArt']!),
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
        ..._songs.map((s) => GestureDetector(
          onTap: () => onSongTap(s),
          child: _trendingTile(s['title']!, s['artist']!, s['albumArt']!),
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
            _moodChip('Chill',  Icons.nights_stay_rounded,         const Color(0xFF5E8BFF)),
            _moodChip('Hype',   Icons.bolt_rounded,                const Color(0xFFFF7043)),
            _moodChip('Sad',    Icons.water_drop_rounded,          const Color(0xFF9B6BFF)),
            _moodChip('Happy',  Icons.wb_sunny_rounded,            const Color(0xFFFFB347)),
            _moodChip('Focus',  Icons.center_focus_strong_rounded, const Color(0xFF2E9E75)),
            _moodChip('Sleep',  Icons.bedtime_rounded,             const Color(0xFF78909C)),
          ],
        ),
      ]),
    );
  }

  Widget _featuredCard(String title, String artist, String genre, String albumArt) => Container(
        width: 140,
        decoration: BoxDecoration(
          color       : surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 10, offset: const Offset(-3, -3)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                blurRadius: 10, offset: const Offset(3, 3)),
            BoxShadow(color: accent.withOpacity(0.10),
                blurRadius: 16, offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(albumArt,
                  width: 46, height: 46, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                        color: accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.music_note_rounded, color: accent, size: 22),
                  )),
            ),
            const Spacer(),
            Text(title,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lexend(
                    color: dark, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(artist,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lexend(color: muted, fontSize: 11)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: accent.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(genre,
                  style: GoogleFonts.lexend(
                      color: accent, fontSize: 9, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      );

  Widget _trendingTile(String title, String artist, String albumArt) => Container(
        margin : const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color       : surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.92),
                blurRadius: 12, offset: const Offset(-4, -4)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                blurRadius: 12, offset: const Offset(4, 4)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow   : [
                BoxShadow(color: Colors.white.withOpacity(0.90),
                    blurRadius: 6, offset: const Offset(-2, -2)),
                BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                    blurRadius: 6, offset: const Offset(2, 2)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(albumArt, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: accent.withOpacity(0.12),
                    child: Icon(Icons.music_note_rounded, color: accent, size: 24),
                  )),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: GoogleFonts.lexend(
                      color: dark, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(artist,
                  style: GoogleFonts.lexend(color: muted, fontSize: 12)),
            ]),
          ),
          Icon(Icons.play_circle_rounded, color: accent, size: 32),
        ]),
      );

  Widget _moodChip(String label, IconData icon, Color color) => Container(
        decoration: BoxDecoration(
          color       : surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 8, offset: const Offset(-2, -2)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.35),
                blurRadius: 8, offset: const Offset(2, 2)),
            BoxShadow(color: color.withOpacity(0.12),
                blurRadius: 12, offset: const Offset(0, 3)),
          ],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.lexend(
                  color: dark, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}