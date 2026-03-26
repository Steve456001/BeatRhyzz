import 'package:flutter/material.dart';

/// BeatRhyz — Centralized Gradient Palette
/// Shuffle happens ONCE per app session (app kill → reopen = new shuffle)
/// Page switches, tab changes — same order maintained throughout

class GradientPalette {
  GradientPalette._();

  // ── All available gradients — rich, vibrant, unique ──
  static const List<GradientEntry> all = [

    // 01 — Golden Sunset
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFF3E0), Color(0xFFFFCC80), Color(0xFFFFB347)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFE07820),
      shadowColor : Color(0xFFFFB347),
      textColor   : Color(0xFF3E2000),
    ),

    // 02 — Rose Blush
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFF0F4), Color(0xFFFFCCDA), Color(0xFFFF99B4)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFD42255),
      shadowColor : Color(0xFFFF6694),
      textColor   : Color(0xFF3E0015),
    ),

    // 03 — Ocean Breeze
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFE8F4FF), Color(0xFFB3D9FF), Color(0xFF66B2FF)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF0066CC),
      shadowColor : Color(0xFF3399FF),
      textColor   : Color(0xFF002244),
    ),

    // 04 — Mint Forest
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFE8FFF4), Color(0xFFB3FFDA), Color(0xFF66FFB2)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF008844),
      shadowColor : Color(0xFF00CC66),
      textColor   : Color(0xFF002211),
    ),

    // 05 — Lavender Dream
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFF5F0FF), Color(0xFFDDCCFF), Color(0xFFBB99FF)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF6633CC),
      shadowColor : Color(0xFF9966FF),
      textColor   : Color(0xFF1A0044),
    ),

    // 06 — Citrus Pop
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFFBE8), Color(0xFFFFEE99), Color(0xFFFFDD44)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFCC9900),
      shadowColor : Color(0xFFFFCC00),
      textColor   : Color(0xFF332200),
    ),

    // 07 — Coral Flame
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFF0EC), Color(0xFFFFBBAA), Color(0xFFFF7755)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFCC3300),
      shadowColor : Color(0xFFFF5533),
      textColor   : Color(0xFF330A00),
    ),

    // 08 — Sky Cotton
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFEEF8FF), Color(0xFFCCEEFF), Color(0xFF99DDFF)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF0088BB),
      shadowColor : Color(0xFF44BBEE),
      textColor   : Color(0xFF002233),
    ),

    // 09 — Berry Jam
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFAEEFF), Color(0xFFEEBBFF), Color(0xFFDD77FF)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF9900CC),
      shadowColor : Color(0xFFCC44FF),
      textColor   : Color(0xFF220033),
    ),

    // 10 — Peach Cream
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFF6F0), Color(0xFFFFDDCC), Color(0xFFFFBB99)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFCC5500),
      shadowColor : Color(0xFFFF8855),
      textColor   : Color(0xFF331100),
    ),

    // 11 — Neon Lime
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFF4FFEC), Color(0xFFCCFF99), Color(0xFFAAFF55)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFF558800),
      shadowColor : Color(0xFF88CC00),
      textColor   : Color(0xFF1A2200),
    ),

    // 12 — Dusty Rose
    GradientEntry(
      gradient: LinearGradient(
        colors: [Color(0xFFFFF0F0), Color(0xFFFFCCCC), Color(0xFFFFAAAA)],
        stops : [0.0, 0.5, 1.0],
        begin : Alignment.topLeft, end: Alignment.bottomRight,
      ),
      accentColor : Color(0xFFBB2222),
      shadowColor : Color(0xFFFF5555),
      textColor   : Color(0xFF330000),
    ),
  ];

  // ── App-session singleton shuffle ──
  // Initialized once when first accessed — lives for the entire app session
  // App kill → reopen = new shuffle ✅
  // Page switch / tab change = same order ✅
  static List<GradientEntry>? _sessionGradients;

  /// Returns the session-level shuffled list.
  /// First call shuffles and caches — subsequent calls return same list.
  static List<GradientEntry> get session {
    _sessionGradients ??= List<GradientEntry>.from(all)..shuffle();
    return _sessionGradients!;
  }

  /// Pick gradient safely from session list by index (wraps around)
  static GradientEntry pick(List<GradientEntry> list, int index) {
    return list[index % list.length];
  }

  /// Pick directly from session by index — shorthand
  static GradientEntry sessionPick(int index) {
    return session[index % session.length];
  }

  /// Returns a NEW shuffled copy — use only if you explicitly want
  /// a fresh shuffle (not recommended for normal pages)
  static List<GradientEntry> shuffled() {
    final list = List<GradientEntry>.from(all);
    list.shuffle();
    return list;
  }
}

/// Holds gradient + matching accent/shadow/text colors
class GradientEntry {
  const GradientEntry({
    required this.gradient,
    required this.accentColor,
    required this.shadowColor,
    required this.textColor,
  });

  final LinearGradient gradient;
  final Color          accentColor;   // play button, icon tint
  final Color          shadowColor;   // box shadow color
  final Color          textColor;     // artist name tint
}