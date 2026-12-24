import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// BargainByte v2 design tokens — premium fintech-meets-food-delivery.
class BBTokens {
  BBTokens._();

  // Brand
  static const csunRed = Color(0xFFCE1126);
  static const csunRedDeep = Color(0xFF8B0A1A);
  static const csunGold = Color(0xFFFFB81C);
  static const matadorBlack = Color(0xFF111114);

  // Accents
  static const successGreen = Color(0xFF22C55E);

  /// Dark enough to read as small text on white and on near-black.
  static const openGreen = Color(0xFF16A34A);
  static const warningAmber = Color(0xFFF59E0B);
  static const aiPurple = Color(0xFF8B5CF6);
  static const aiCyan = Color(0xFF06B6D4);

  // Light surfaces (warmer off-white, gentler on the eye)
  static const lightBg = Color(0xFFFAF8F4);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInk = Color(0xFF0B0B10);
  static const lightMuted = Color(0xFF6B7280);
  static const lightDivider = Color(0xFFEDEAE3);

  // Dark surfaces (true-black OLED with elevated near-black cards)
  static const darkBg = Color(0xFF07070A);
  static const darkSurface = Color(0xFF101117);
  static const darkSurfaceElevated = Color(0xFF181922);
  static const darkInk = Color(0xFFF6F6F8);
  static const darkMuted = Color(0xFF9CA3AF);
  static const darkDivider = Color(0xFF22232C);

  // Spacing
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s48 = 48.0;

  // Radii
  static const r8 = 8.0;
  static const r12 = 12.0;
  static const r16 = 16.0;
  static const r20 = 20.0;
  static const r24 = 24.0;
  static const r32 = 32.0;

  // Animation durations
  static const fast = Duration(milliseconds: 180);
  static const med = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);
}

/// Window widths where the layout changes.
class BBBreakpoints {
  BBBreakpoints._();

  /// Side rail and columns instead of a bottom bar.
  static const wide = 900.0;
}

/// Theme-aware semantic colors, accessed via [BBColors.of(context)].
class BBColors {
  const BBColors({
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.ink,
    required this.muted,
    required this.divider,
    required this.brand,
    required this.brandDeep,
    required this.accent,
  });

  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color ink;
  final Color muted;
  final Color divider;
  final Color brand;
  final Color brandDeep;
  final Color accent;

  static BBColors of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _dark : _light;
  }

  static const _light = BBColors(
    bg: BBTokens.lightBg,
    surface: BBTokens.lightSurface,
    surfaceElevated: BBTokens.lightSurface,
    ink: BBTokens.lightInk,
    muted: BBTokens.lightMuted,
    divider: BBTokens.lightDivider,
    brand: BBTokens.csunRed,
    brandDeep: BBTokens.csunRedDeep,
    accent: BBTokens.csunGold,
  );

  static const _dark = BBColors(
    bg: BBTokens.darkBg,
    surface: BBTokens.darkSurface,
    surfaceElevated: BBTokens.darkSurfaceElevated,
    ink: BBTokens.darkInk,
    muted: BBTokens.darkMuted,
    divider: BBTokens.darkDivider,
    brand: BBTokens.csunRed,
    brandDeep: BBTokens.csunRedDeep,
    accent: BBTokens.csunGold,
  );
}

/// Typographic scale — Space Grotesk display + Inter UI.
class BBText {
  BBText._();

  static TextStyle get display => GoogleFonts.spaceGrotesk(
        fontSize: 44,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.4,
        height: 1.05,
      );

  static TextStyle get h1 => GoogleFonts.spaceGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.15,
      );

  static TextStyle get h2 => GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.2,
      );

  static TextStyle get h3 => GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        height: 1.25,
      );

  static TextStyle get body => GoogleFonts.inter(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.4,
      );

  static TextStyle get bodyStrong => GoogleFonts.inter(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        height: 1.4,
      );

  static TextStyle get caption => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
      );

  static TextStyle get overline => GoogleFonts.inter(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        height: 1.2,
      );

  static TextStyle get mono => GoogleFonts.jetBrainsMono(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );
}

/// App-wide [ThemeData] for BargainByte v2.
class BBTheme {
  BBTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final c = dark ? BBColors._dark : BBColors._light;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: c.bg,
      colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light())
          .copyWith(
        primary: c.brand,
        secondary: c.accent,
        surface: c.surface,
        onPrimary: Colors.white,
        onSurface: c.ink,
      ),
      textTheme: TextTheme(
        displayLarge: BBText.display.copyWith(color: c.ink),
        headlineLarge: BBText.h1.copyWith(color: c.ink),
        headlineMedium: BBText.h2.copyWith(color: c.ink),
        titleLarge: BBText.h3.copyWith(color: c.ink),
        bodyLarge: BBText.body.copyWith(color: c.ink),
        bodyMedium: BBText.body.copyWith(color: c.ink),
        labelLarge: BBText.bodyStrong.copyWith(color: c.ink),
        labelSmall: BBText.caption.copyWith(color: c.muted),
      ),
      iconTheme: IconThemeData(color: c.ink),
      dividerColor: c.divider,
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.brand.withValues(alpha: 0.14),
        checkmarkColor: c.brand,
        side: BorderSide(color: c.divider),
        shape: const StadiumBorder(),
        labelStyle: BBText.caption.copyWith(color: c.ink),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
