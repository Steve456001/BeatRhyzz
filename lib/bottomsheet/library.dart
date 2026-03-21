import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({
    super.key,
    required this.surface,
    required this.dark,
    required this.muted,
    required this.accent,
  });
  final Color surface, dark, muted, accent;

  @override
  Widget build(BuildContext context) {
    final sections = [
      {'label': 'Recently Played', 'icon': Icons.history_rounded,           'count': '12'},
      {'label': 'Liked Songs',     'icon': Icons.favorite_rounded,           'count': '47'},
      {'label': 'Downloads',       'icon': Icons.download_done_rounded,      'count': '8'},
      {'label': 'Artists',         'icon': Icons.people_outline_rounded,     'count': '23'},
      {'label': 'Albums',          'icon': Icons.album_rounded,              'count': '15'},
      {'label': 'Podcasts',        'icon': Icons.podcasts_rounded,           'count': '5'},
    ];
    final recent = [
      'Neelothi', 'Adada Mazhaida', 'Pottala Muttaye',
      'Kannaana Kanney', 'Rowdy Baby',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your Library',
            style: GoogleFonts.lexend(
                color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap       : true,
          physics          : const NeverScrollableScrollPhysics(),
          crossAxisCount   : 2,
          crossAxisSpacing : 10,
          mainAxisSpacing  : 10,
          childAspectRatio : 2.4,
          children: sections.map((s) =>
              _libSection(s['label'] as String, s['icon'] as IconData, s['count'] as String))
              .toList(),
        ),
        const SizedBox(height: 22),
        Text('Recently Played',
            style: GoogleFonts.lexend(
                color: dark, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        ...recent.map((t) => _recentTile(t)),
      ]),
    );
  }

  Widget _libSection(String label, IconData icon, String count) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 8, offset: const Offset(-3, -3)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.35),
                blurRadius: 8, offset: const Offset(3, 3)),
            BoxShadow(color: accent.withOpacity(0.08),
                blurRadius: 12, offset: const Offset(0, 3)),
          ],
        ),
        child: Row(children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.lexend(
                  color: dark, fontSize: 12, fontWeight: FontWeight.w600)),
              Text('$count items',
                  style: GoogleFonts.lexend(color: muted, fontSize: 10)),
            ],
          )),
        ]),
      );

  Widget _recentTile(String title) => Container(
        margin : const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 8, offset: const Offset(-2, -2)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.30),
                blurRadius: 8, offset: const Offset(2, 2)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.music_note_rounded, color: accent, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title,
              style: GoogleFonts.lexend(
                  color: dark, fontSize: 13, fontWeight: FontWeight.w500))),
          Icon(Icons.more_vert_rounded, color: muted, size: 18),
        ]),
      );
}