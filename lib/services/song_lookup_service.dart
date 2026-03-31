import 'dart:convert';

import 'package:beatrhyz/core/app_config.dart';
import 'package:beatrhyz/features/music/presentation/providers/music_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SongLookupService {
  static Future<SongItem?> resolveByTitle(String title) async {
    final query = title.trim();
    if (query.isEmpty) return null;

    try {
      final uri = AppConfig.jiosaavnSearchSongsUri({
        'query': query,
        'limit': '10',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final results = body['data']?['results'] as List<dynamic>? ?? [];

      SongItem? best;
      var bestScore = -1;
      final target = _norm(query);

      for (final raw in results) {
        final map = raw as Map<String, dynamic>;
        final song = _fromJson(map);
        if (song == null) continue;

        final score = _score(target, _norm(song.title));
        if (score > bestScore) {
          best = song;
          bestScore = score;
        }
      }

      return best;
    } catch (e) {
      debugPrint('❌ [SongLookupService] resolveByTitle("$title") failed: $e');
      return null;
    }
  }

  static SongItem? _fromJson(Map<String, dynamic> json) {
    try {
      final title = _decode(json['name'] as String? ?? '').trim();
      if (title.isEmpty) return null;

      final artists = (json['artists']?['primary'] as List<dynamic>? ?? [])
          .map((a) => (a['name'] as String? ?? '').trim())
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

      return SongItem(
        title: title,
        artist: artists.isNotEmpty ? _decode(artists) : 'Unknown',
        audioAsset: audioUrl,
        albumArt: albumArt,
      );
    } catch (_) {
      return null;
    }
  }

  static int _score(String query, String candidate) {
    if (query == candidate) return 100;
    if (candidate.startsWith(query)) return 90;
    if (candidate.contains(query)) return 80;

    final qWords = query.split(' ').where((w) => w.isNotEmpty).toList();
    final cWords = candidate.split(' ').where((w) => w.isNotEmpty).toSet();
    final overlap = qWords.where(cWords.contains).length;
    return overlap;
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'\(.*?\)'), ' ')
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _decode(String s) => s
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&apos;', "'");
}
