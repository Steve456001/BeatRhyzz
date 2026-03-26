import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DeepLinkHandler {
  static const _channel = MethodChannel('com.example.beatrhyz/deeplink');
  StreamSubscription? _sub;

  void init(void Function(String title, String artist, String? url) onLink) {

    // ── Cold start — app was killed ──
    _channel.invokeMethod<String>('getInitialLink').then((link) {
      if (link != null && link.isNotEmpty) {
        debugPrint('🔗 [DeepLink] Cold: $link');
        _parse(link, onLink);
      }
    }).catchError((e) {
      debugPrint('⚠️ [DeepLink] getInitialLink error: $e');
    });

    // ── Warm start — app already open ──
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink') {
        final link = call.arguments as String?;
        if (link != null && link.isNotEmpty) {
          debugPrint('🔗 [DeepLink] Warm: $link');
          _parse(link, onLink);
        }
      }
    });
  }

  void _parse(
    String link,
    void Function(String, String, String?) onLink,
  ) {
    try {
      final uri    = Uri.parse(link);
      if (uri.scheme != 'beatrhyz') return;
      final params = uri.queryParameters;
      final title  = Uri.decodeComponent(params['t'] ?? params['title'] ?? '');
      final artist = Uri.decodeComponent(params['a'] ?? params['artist'] ?? '');
      final rawUrl = params['u'] ?? params['url'];
      final url    = rawUrl != null ? Uri.decodeComponent(rawUrl) : null;
      if (title.isEmpty) return;
      debugPrint('✅ [DeepLink] title=$title artist=$artist');
      onLink(title, artist, url);
    } catch (e) {
      debugPrint('❌ [DeepLink] parse error: $e');
    }
  }

  void dispose() {
    _sub?.cancel();
    _channel.setMethodCallHandler(null);
  }
}