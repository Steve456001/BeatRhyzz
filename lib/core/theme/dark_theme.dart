import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {

  // ── Light palette ──
  static const Color _lBg      = Color(0xFFE8E8EE);
  static const Color _lSurface = Color(0xFFEEEEF4);
  static const Color _lDark    = Color(0xFF2C2C3E);
  static const Color _lMuted   = Color(0xFF9898A8);
  static const Color _lAccent  = Color(0xFF6060A0);

  // ── Dark palette ──
  static const Color _dBg      = Color(0xFF12121A);
  static const Color _dSurface = Color(0xFF1C1C28);
  static const Color _dDark    = Color(0xFFE8E8F0);
  static const Color _dMuted   = Color(0xFF6868A8);
  static const Color _dAccent  = Color(0xFF9090D0);

  // ── Expose colors so widgets can read them ──
  static Color bg(bool dark)      => dark ? _dBg      : _lBg;
  static Color surface(bool dark) => dark ? _dSurface : _lSurface;
  static Color text(bool dark)    => dark ? _dDark    : _lDark;
  static Color muted(bool dark)   => dark ? _dMuted   : _lMuted;
  static Color accent(bool dark)  => dark ? _dAccent  : _lAccent;

  // ── Light ThemeData ──
  static ThemeData get light => _build(
    brightness  : Brightness.light,
    bg          : _lBg,
    surface     : _lSurface,
    text        : _lDark,
    muted       : _lMuted,
    accent      : _lAccent,
    statusStyle : SystemUiOverlayStyle.dark,
  );

  // ── Dark ThemeData ──
  static ThemeData get dark => _build(
    brightness  : Brightness.dark,
    bg          : _dBg,
    surface     : _dSurface,
    text        : _dDark,
    muted       : _dMuted,
    accent      : _dAccent,
    statusStyle : SystemUiOverlayStyle.light,
  );

  static ThemeData _build({
    required Brightness            brightness,
    required Color                 bg,
    required Color                 surface,
    required Color                 text,
    required Color                 muted,
    required Color                 accent,
    required SystemUiOverlayStyle  statusStyle,
  }) {
    return ThemeData(
      brightness       : brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness   : brightness,
        primary      : accent,
        onPrimary    : Colors.white,
        secondary    : accent,
        onSecondary  : Colors.white,
        surface      : surface,
        onSurface    : text,
        error        : const Color(0xFFE05C5C),
        onError      : Colors.white,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor     : bg,
        elevation           : 0,
        systemOverlayStyle  : statusStyle,
        iconTheme           : IconThemeData(color: text),
        titleTextStyle      : GoogleFonts.lexend(
          color     : text,
          fontSize  : 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.2,
        ),
      ),
      cardColor               : surface,
      dividerColor            : brightness == Brightness.dark
          ? const Color(0xFF2C2C3E)
          : const Color(0xFFD0D0DA),
      iconTheme               : IconThemeData(color: text),
      textTheme               : GoogleFonts.lexendTextTheme().apply(
        bodyColor     : text,
        displayColor  : text,
      ),
      switchTheme: SwitchThemeData(
        thumbColor : WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : Colors.white),
        trackColor : WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? accent.withOpacity(0.55)
                : muted.withOpacity(0.30)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor  : accent,
        inactiveTrackColor: accent.withOpacity(0.18),
        thumbColor        : accent,
        overlayShape      : SliderComponentShape.noOverlay,
        trackHeight       : 5,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      useMaterial3: false,
    );
  }
}