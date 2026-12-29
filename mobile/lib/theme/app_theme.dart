import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const seed = Color(0xFF5B3FA0);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );

    final textTheme = _textTheme(base.textTheme);

    const buttonMin = Size(48, 52);
    final paddedButton = ButtonStyle(
      minimumSize: WidgetStateProperty.all(buttonMin),
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      visualDensity: VisualDensity.standard,
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(style: paddedButton),
      outlinedButtonTheme: OutlinedButtonThemeData(style: paddedButton),
      elevatedButtonTheme: ElevatedButtonThemeData(style: paddedButton),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.all(12),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        labelStyle: textTheme.labelLarge,
      ),
      listTileTheme: const ListTileThemeData(
        minVerticalPadding: 12,
        minTileHeight: 64,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: scheme.secondaryContainer,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    return TextTheme(
      displayLarge: GoogleFonts.cinzel(textStyle: base.displayLarge, fontSize: 32, fontWeight: FontWeight.w700),
      displayMedium: GoogleFonts.cinzel(textStyle: base.displayMedium, fontSize: 28, fontWeight: FontWeight.w700),
      displaySmall: GoogleFonts.cinzel(textStyle: base.displaySmall, fontSize: 24, fontWeight: FontWeight.w700),
      headlineLarge: GoogleFonts.oswald(textStyle: base.headlineLarge, fontSize: 26, fontWeight: FontWeight.w600),
      headlineMedium: GoogleFonts.oswald(textStyle: base.headlineMedium, fontSize: 22, fontWeight: FontWeight.w600),
      headlineSmall: GoogleFonts.oswald(textStyle: base.headlineSmall, fontSize: 20, fontWeight: FontWeight.w600),
      titleLarge: GoogleFonts.oswald(textStyle: base.titleLarge, fontSize: 20, fontWeight: FontWeight.w600),
      titleMedium: GoogleFonts.oswald(textStyle: base.titleMedium, fontSize: 17, fontWeight: FontWeight.w600),
      titleSmall: GoogleFonts.inter(textStyle: base.titleSmall, fontSize: 15, fontWeight: FontWeight.w600),
      bodyLarge: GoogleFonts.inter(textStyle: base.bodyLarge, fontSize: 16, height: 1.4),
      bodyMedium: GoogleFonts.inter(textStyle: base.bodyMedium, fontSize: 15, height: 1.4),
      bodySmall: GoogleFonts.inter(textStyle: base.bodySmall, fontSize: 13, height: 1.35),
      labelLarge: GoogleFonts.inter(textStyle: base.labelLarge, fontSize: 15, fontWeight: FontWeight.w600),
      labelMedium: GoogleFonts.inter(textStyle: base.labelMedium, fontSize: 13, fontWeight: FontWeight.w600),
    );
  }
}
