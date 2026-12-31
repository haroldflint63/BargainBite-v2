import 'package:flutter/material.dart';

/// BargainByte design tokens. Status colors are dark enough to read as text on
/// white and on their own light badge; [BBColors] has lighter ones for the dark
/// theme. test/accessibility_test.dart measures them.
class BBTokens {
  BBTokens._();

  // Brand
  static const csunRed = Color(0xFFC8102E);
  static const csunRedDeep = Color(0xFF970C24);
  static const csunGold = Color(0xFFFFB81C);
  static const matadorBlack = Color(0xFF111114);

  // Accents
  static const successGreen = Color(0xFF137538);
  static const warningAmber = Color(0xFFA34B08);
  static const aiPurple = Color(0xFF7C3AED);
  static const satelliteBlue = Color(0xFF1D5BE0);

  // Light surfaces (warmer off-white, gentler on the eye)
  static const lightBg = Color(0xFFFAFAF8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInk = Color(0xFF18181B);
  static const lightMuted = Color(0xFF5F6470);
  static const lightDivider = Color(0xFFE7E5E0);
  static const lightOutline = Color(0xFF80858F);

  // Dark surfaces (true-black OLED with elevated near-black cards)
  static const darkBg = Color(0xFF111113);
  static const darkSurface = Color(0xFF1B1B1F);
  static const darkSurfaceElevated = Color(0xFF242429);
  static const darkInk = Color(0xFFF6F6F8);
  static const darkMuted = Color(0xFFA9AEB9);
  static const darkDivider = Color(0xFF34343B);
  static const darkOutline = Color(0xFF70747F);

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

  /// Larger text needs more room, so it turns to the phone layout sooner, as
  /// zooming in a browser does.
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >=
      MediaQuery.textScalerOf(context).scale(wide);

  /// Whether the text is so large that things beside each other should go
  /// below each other.
  static bool isLargeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) >= 1.4;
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
    required this.outline,
    required this.brand,
    required this.brandDeep,
    required this.accent,
    required this.link,
    required this.good,
    required this.warn,
    required this.ai,
    required this.satellite,
  });

  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color ink;
  final Color muted;
  final Color divider;

  /// The border of fields, at least 3:1 against the page.
  final Color outline;
  final Color brand;
  final Color brandDeep;
  final Color accent;

  // Colors for text and icons. [brand] is for fills behind white text.
  final Color link;
  final Color good;
  final Color warn;
  final Color ai;
  final Color satellite;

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
    outline: BBTokens.lightOutline,
    brand: BBTokens.csunRed,
    brandDeep: BBTokens.csunRedDeep,
    accent: BBTokens.csunGold,
    link: BBTokens.csunRed,
    good: BBTokens.successGreen,
    warn: BBTokens.warningAmber,
    ai: BBTokens.aiPurple,
    satellite: BBTokens.satelliteBlue,
  );

  static const _dark = BBColors(
    bg: BBTokens.darkBg,
    surface: BBTokens.darkSurface,
    surfaceElevated: BBTokens.darkSurfaceElevated,
    ink: BBTokens.darkInk,
    muted: BBTokens.darkMuted,
    divider: BBTokens.darkDivider,
    outline: BBTokens.darkOutline,
    brand: BBTokens.csunRed,
    brandDeep: BBTokens.csunRedDeep,
    accent: BBTokens.csunGold,
    link: Color(0xFFFF8A98),
    good: Color(0xFF6EE7A0),
    warn: Color(0xFFFBBF6B),
    ai: Color(0xFFC4A7FF),
    satellite: Color(0xFF93B4FF),
  );
}

/// Type sizes: Plus Jakarta Sans for headings, Inter for the rest. The fonts
/// ship with the app, so text never changes size after the first frame.
class BBText {
  BBText._();

  /// For text that is large to begin with. It grows less than other text, as
  /// on phones, so that long words still fit.
  static TextScaler largeScaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);

  static const _heading = 'PlusJakartaSans';
  static const _text = 'Inter';

  static const display = TextStyle(
    fontFamily: _heading,
    fontSize: 44,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.4,
    height: 1.05,
  );

  static const h1 = TextStyle(
    fontFamily: _heading,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.15,
  );

  static const h2 = TextStyle(
    fontFamily: _heading,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.2,
  );

  static const h3 = TextStyle(
    fontFamily: _text,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    height: 1.25,
  );

  static const body = TextStyle(
    fontFamily: _text,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.4,
  );

  static const bodyStrong = TextStyle(
    fontFamily: _text,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  );

  static const caption = TextStyle(
    fontFamily: _text,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.3,
  );

  static const overline = TextStyle(
    fontFamily: _text,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    height: 1.2,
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
        outline: c.muted,
        outlineVariant: c.divider,
      ),
      textTheme: TextTheme(
        displayLarge: BBText.display.copyWith(color: c.ink),
        headlineLarge: BBText.h1.copyWith(color: c.ink),
        headlineMedium: BBText.h2.copyWith(color: c.ink),
        titleLarge: BBText.h3.copyWith(color: c.ink),
        titleMedium: BBText.bodyStrong.copyWith(color: c.ink),
        titleSmall: BBText.caption.copyWith(color: c.ink),
        bodyLarge: BBText.body.copyWith(color: c.ink),
        bodyMedium: BBText.body.copyWith(color: c.ink),
        bodySmall: BBText.caption.copyWith(color: c.muted),
        labelLarge: BBText.bodyStrong.copyWith(color: c.ink),
        labelMedium: BBText.caption.copyWith(color: c.ink),
        labelSmall: BBText.caption.copyWith(color: c.muted),
      ),
      iconTheme: IconThemeData(color: c.ink),
      dividerColor: c.divider,
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.brand.withValues(alpha: 0.14),
        checkmarkColor: c.link,
        side: BorderSide(color: c.divider),
        shape: const StadiumBorder(),
        labelStyle: BBText.caption.copyWith(color: c.ink),
      ),
      // FocusRing shows the focus. A tint would also stay after a click.
      focusColor: Colors.transparent,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: BBText.bodyStrong,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BBTokens.r12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: BBText.bodyStrong,
          side: BorderSide(color: c.divider),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BBTokens.r12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.link,
          minimumSize: const Size(44, 44),
          textStyle: BBText.bodyStrong,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        labelStyle: BBText.body.copyWith(color: c.muted),
        hintStyle: BBText.body.copyWith(color: c.muted),
        helperStyle: BBText.caption.copyWith(color: c.muted),
        errorStyle: BBText.caption.copyWith(color: c.link),
        helperMaxLines: 3,
        errorMaxLines: 3,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          borderSide: BorderSide(color: c.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          borderSide: BorderSide(color: c.link, width: 2),
        ),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BBTokens.r12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.brand.withValues(alpha: 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? c.link : c.muted)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            BBText.overline.copyWith(
                color:
                    states.contains(WidgetState.selected) ? c.link : c.muted)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        // Keeps the bar the same color when the page scrolls under it.
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: BBText.h3.copyWith(color: c.ink),
      ),
      // On Android, Flutter's own icon also says "Back", like the button.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(Icons.arrow_back),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.brand,
        linearTrackColor: c.divider,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        width: 440,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
