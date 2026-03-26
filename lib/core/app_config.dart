import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String _require(String key) {
    final value = dotenv.env[key]?.trim();
    if (value == null || value.isEmpty) {
      throw Exception('Missing required env variable: $key');
    }
    return value;
  }

  static String get jiosaavnApiBase => _require('JIOSAAVN_API_BASE');

  static Uri jiosaavnSearchSongsUri(Map<String, String> queryParameters) {
    return Uri.parse(
      '$jiosaavnApiBase/search/songs',
    ).replace(queryParameters: queryParameters);
  }
}
