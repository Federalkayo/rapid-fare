import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ── Brand Colors (from DESIGN.md) ──────────────────────────────────────────
  static const Color primary            = Color(0xFFA04100);
  static const Color onPrimary          = Color(0xFFFFFFFF);
  static const Color primaryContainer   = Color(0xFFFF6B00); // Crave Orange
  static const Color onPrimaryContainer = Color(0xFF572000);
  static const Color inversePrimary     = Color(0xFFFFB693);

  static const Color secondary            = Color(0xFF5D5F5F);
  static const Color onSecondary          = Color(0xFFFFFFFF);
  static const Color secondaryContainer   = Color(0xFFDFE0E0);
  static const Color onSecondaryContainer = Color(0xFF616363);

  static const Color tertiary            = Color(0xFF1B6D24); // Eco green
  static const Color onTertiary          = Color(0xFFFFFFFF);
  static const Color tertiaryContainer   = Color(0xFF5BAA59);
  static const Color onTertiaryContainer = Color(0xFF003A0A);

  static const Color error            = Color(0xFFBA1A1A);
  static const Color onError          = Color(0xFFFFFFFF);
  static const Color errorContainer   = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // ── Surface / Background ───────────────────────────────────────────────────
  static const Color surface                 = Color(0xFFF9F9F9);
  static const Color surfaceDim              = Color(0xFFDADADA);
  static const Color surfaceBright           = Color(0xFFF9F9F9);
  static const Color surfaceContainerLowest  = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow     = Color(0xFFF3F3F3);
  static const Color surfaceContainer        = Color(0xFFEEEEEE);
  static const Color surfaceContainerHigh    = Color(0xFFE8E8E8);
  static const Color surfaceContainerHighest = Color(0xFFE2E2E2);
  static const Color onSurface              = Color(0xFF1A1C1C);
  static const Color onSurfaceVariant       = Color(0xFF5A4136);
  static const Color inverseSurface         = Color(0xFF2F3131);
  static const Color inverseOnSurface       = Color(0xFFF1F1F1);

  static const Color outline        = Color(0xFF8E7164);
  static const Color outlineVariant = Color(0xFFE2BFB0);
  static const Color surfaceTint    = Color(0xFFA04100);

  static const Color background   = Color(0xFFF9F9F9);
  static const Color onBackground = Color(0xFF1A1C1C);
  static const Color surfaceVariant = Color(0xFFE2E2E2);

  // ── Semantic shortcuts ─────────────────────────────────────────────────────
  static const Color craveOrange = primaryContainer; // #FF6B00 — CTAs, highlights
  static const Color ecoGreen    = tertiary;          // #1B6D24 — organic badges
  static const Color cardSurface = surfaceContainerLowest; // #FFFFFF — cards

  // ── Shadows ────────────────────────────────────────────────────────────────
  // Level 1 — cards
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D000000), blurRadius: 4, offset: Offset(0, 2)),
  ];
  // Level 2 — primary buttons
  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x33FF6B00), blurRadius: 8, offset: Offset(0, 4)),
  ];

  // ── Spacing (4px baseline grid) ────────────────────────────────────────────
  static const double spaceXs  = 4;
  static const double spaceSm  = 8;
  static const double spaceMd  = 16;
  static const double spaceLg  = 24;
  static const double spaceXl  = 32;
  static const double marginMobile = 16;
  static const double gutterMobile = 12;

  // ── Border Radius ──────────────────────────────────────────────────────────
  static const double radiusSm   = 4;
  static const double radiusMd   = 8;   // cards, inputs
  static const double radiusLg   = 16;  // restaurant cards, banners
  static const double radiusXl   = 24;  // buttons, search bar
  static const double radiusFull = 999; // pill shapes

  // ── Text Styles (Inter font, from DESIGN.md typography) ───────────────────
  static TextStyle _inter(double size, FontWeight weight, double lineH,
      {double letterSpacing = 0}) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        height: lineH / size,
        letterSpacing: letterSpacing,
        color: onSurface,
      );

  static final TextStyle displayLg = _inter(45, FontWeight.w700, 52,
      letterSpacing: -0.9);   // -0.02em × 45px

  static final TextStyle headlineLg = _inter(32, FontWeight.w600, 40,
      letterSpacing: -0.32);  // -0.01em × 32px

  static final TextStyle headlineLgMobile = _inter(24, FontWeight.w600, 32);

  static final TextStyle titleLg = _inter(22, FontWeight.w500, 28);

  static final TextStyle titleMd = _inter(16, FontWeight.w500, 24,
      letterSpacing: 0.15);

  static final TextStyle bodyLg = _inter(16, FontWeight.w400, 24,
      letterSpacing: 0.5);

  static final TextStyle bodyMd = _inter(14, FontWeight.w400, 20,
      letterSpacing: 0.25);

  static final TextStyle labelLg = _inter(14, FontWeight.w500, 20,
      letterSpacing: 0.1);

  static final TextStyle labelSm = _inter(11, FontWeight.w500, 16,
      letterSpacing: 0.5);

  // ── Light Theme ────────────────────────────────────────────────────────────
  static ThemeData get lightTheme {
    final colorScheme = const ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: tertiary,
      onTertiary: onTertiary,
      tertiaryContainer: tertiaryContainer,
      onTertiaryContainer: onTertiaryContainer,
      error: error,
      onError: onError,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      inverseSurface: inverseSurface,
      onInverseSurface: inverseOnSurface,
      inversePrimary: inversePrimary,
      surfaceTint: surfaceTint,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: _buildTextTheme(),
      appBarTheme: _buildAppBarTheme(),
      elevatedButtonTheme: _buildElevatedButtonTheme(),
      outlinedButtonTheme: _buildOutlinedButtonTheme(),
      inputDecorationTheme: _buildInputDecorationTheme(),
      cardTheme: _buildCardTheme(),
      chipTheme: _buildChipTheme(),
      navigationBarTheme: _buildNavigationBarTheme(),
      bottomNavigationBarTheme: _buildBottomNavTheme(),
      dividerTheme: const DividerThemeData(
        color: outlineVariant,
        thickness: 1,
      ),
    );
  }

  // ── Text Theme ─────────────────────────────────────────────────────────────
  static TextTheme _buildTextTheme() => TextTheme(
    displayLarge: displayLg,
    headlineLarge: headlineLg,
    headlineMedium: headlineLgMobile,
    titleLarge: titleLg,
    titleMedium: titleMd,
    bodyLarge: bodyLg,
    bodyMedium: bodyMd,
    labelLarge: labelLg,
    labelSmall: labelSm,
  );

  // ── AppBar ─────────────────────────────────────────────────────────────────
  static AppBarTheme _buildAppBarTheme() => AppBarTheme(
    backgroundColor: background,
    foregroundColor: onSurface,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: GoogleFonts.inter(
      fontSize: 22,
      fontWeight: FontWeight.w500,
      color: onSurface,
    ),
    iconTheme: const IconThemeData(color: onSurface, size: 24),
  );

  // ── Elevated Button (primary — orange pill) ────────────────────────────────
  static ElevatedButtonThemeData _buildElevatedButtonTheme() =>
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(double.infinity, 52),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: labelLg,
          shadowColor: Colors.transparent,
        ).copyWith(
          overlayColor: WidgetStateProperty.all(
            Colors.white.withAlpha(30),
          ),
        ),
      );

  // ── Outlined Button (secondary — white + orange border) ───────────────────
  static OutlinedButtonThemeData _buildOutlinedButtonTheme() =>
      OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(double.infinity, 52),
          shape: const StadiumBorder(),
          side: const BorderSide(color: primary, width: 1.5),
          textStyle: labelLg,
        ),
      );

  // ── Input Fields ───────────────────────────────────────────────────────────
  static InputDecorationTheme _buildInputDecorationTheme() =>
      InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceMd,
          vertical: spaceMd,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: error),
        ),
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          color: onSurfaceVariant,
        ),
        prefixIconColor: onSurfaceVariant,
        suffixIconColor: onSurfaceVariant,
      );

  // ── Cards ──────────────────────────────────────────────────────────────────
  static CardThemeData _buildCardTheme() => CardThemeData(
    color: cardSurface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    ),
    shadowColor: const Color(0x0D000000),
    margin: EdgeInsets.zero,
  );

  // ── Chips (filter / category) ──────────────────────────────────────────────
  static ChipThemeData _buildChipTheme() => ChipThemeData(
    backgroundColor: surfaceContainer,
    selectedColor: primary,
    labelStyle: labelLg.copyWith(color: onSurface),
    secondaryLabelStyle: labelLg.copyWith(color: onPrimary),
    padding: const EdgeInsets.symmetric(
      horizontal: spaceMd,
      vertical: spaceXs,
    ),
    shape: const StadiumBorder(),
    side: BorderSide.none,
  );

  // ── Bottom Navigation Bar (Material 3 style) ───────────────────────────────
  static NavigationBarThemeData _buildNavigationBarTheme() =>
      NavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        indicatorColor: primaryContainer.withAlpha(30),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return labelSm.copyWith(color: primary);
          }
          return labelSm.copyWith(color: secondary);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: secondary, size: 24);
        }),
        elevation: 4,
        shadowColor: const Color(0x1A000000),
      );

  static BottomNavigationBarThemeData _buildBottomNavTheme() =>
      BottomNavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        selectedItemColor: primary,
        unselectedItemColor: secondary,
        selectedLabelStyle: labelSm.copyWith(color: primary),
        unselectedLabelStyle: labelSm.copyWith(color: secondary),
        type: BottomNavigationBarType.fixed,
        elevation: 4,
      );
}