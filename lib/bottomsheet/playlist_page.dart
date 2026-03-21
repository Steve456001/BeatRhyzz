import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PlaylistPage extends StatelessWidget {
  const PlaylistPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
  });
  final Color surface, dark, muted, accent;

  @override
  Widget build(BuildContext context) {
    final playlists = [
      {'name': 'Late Night Vibes', 'count': '24 tracks', 'icon': '🌙'},
      {'name': 'Tamil Classics',   'count': '18 tracks', 'icon': '🎵'},
      {'name': 'Workout Mode',     'count': '32 tracks', 'icon': '⚡'},
      {'name': 'Chill Sunday',     'count': '15 tracks', 'icon': '☕'},
      {'name': 'Road Trip',        'count': '28 tracks', 'icon': '🚗'},
      {'name': 'Study Focus',      'count': '20 tracks', 'icon': '📚'},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Your Playlists',
              style: GoogleFonts.lexend(
                  color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
          const Spacer(),
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(color: Colors.white.withOpacity(0.90),
                      blurRadius: 6, offset: const Offset(-2, -2)),
                  BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.40),
                      blurRadius: 6, offset: const Offset(2, 2)),
                ],
              ),
              child: Row(children: [
                Icon(Icons.add_rounded, color: accent, size: 16),
                const SizedBox(width: 4),
                Text('New',
                    style: GoogleFonts.lexend(
                        color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        ...playlists.map((p) => _playlistTile(p['icon']!, p['name']!, p['count']!)),
      ]),
    );
  }

  Widget _playlistTile(String emoji, String name, String count) => Container(
        margin : const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 10, offset: const Offset(-3, -3)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.35),
                blurRadius: 10, offset: const Offset(3, 3)),
            BoxShadow(color: accent.withOpacity(0.08),
                blurRadius: 14, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: GoogleFonts.lexend(
                  color: dark, fontSize: 14, fontWeight: FontWeight.w600)),
              Text(count, style: GoogleFonts.lexend(color: muted, fontSize: 11)),
            ],
          )),
          Icon(Icons.chevron_right_rounded, color: muted, size: 20),
        ]),
      );
}