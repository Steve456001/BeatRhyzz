import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends StateNotifier<bool> {
  static const _kDarkMode = 'pref_dark_mode';

  ThemeProvider() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_kDarkMode) ?? false;
  }

  Future<void> setDark(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, value);
  }

  Future<void> toggle() => setDark(!state);
}

final themeProvider = StateNotifierProvider<ThemeProvider, bool>((ref) {
  return ThemeProvider();
});
