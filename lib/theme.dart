import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Option A · Clean & minimal: white, black text and buttons, blush pink accents.
class AppColors {
  static const background = Colors.white;
  static const text = Color(0xFF111111);
  static const accent = Color(0xFF111111); // main actions and highlights are black
  static const blush = Color(0xFFF4C7D0); // the add button, small highlights
  static const blushSoft = Color(0xFFFBEAEE); // selected chips, planned days, soft badges
  static const muted = Color(0xFF6B6B6B);
  static const card = Color(0xFFFAFAFA); // photo tiles and cards on white
  static const line = Color(0xFFEEEEEE);
  static const chipBorder = Color(0xFFE5E5E5);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blush,
      primary: AppColors.text,
      onPrimary: Colors.white,
      secondaryContainer: AppColors.blushSoft,
      onSecondaryContainer: AppColors.text,
      surface: AppColors.background,
      onSurface: AppColors.text,
    ),
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkSparkle.splashFactory,
  );
  final body = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );
  TextStyle? heading(TextStyle? s, {double spacing = -0.5}) =>
      s?.copyWith(fontWeight: FontWeight.w700, letterSpacing: spacing, color: AppColors.text);

  const pill = StadiumBorder();
  return base.copyWith(
    textTheme: body.copyWith(
      displaySmall: heading(body.displaySmall, spacing: -1),
      headlineMedium: heading(body.headlineMedium, spacing: -0.8),
      headlineSmall: heading(body.headlineSmall),
      titleLarge: heading(body.titleLarge, spacing: -0.3),
      titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: body.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: AppColors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: AppColors.text,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFE5E5E5),
        disabledForegroundColor: AppColors.muted,
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        shape: pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.chipBorder),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        shape: pill,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.text),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.text,
      foregroundColor: Colors.white,
      elevation: 1,
      shape: pill,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.blushSoft,
      side: const BorderSide(color: AppColors.chipBorder),
      shape: pill,
      showCheckmark: false,
      labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.text),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.chipBorder)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.text : Colors.white),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.text,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.text,
      dividerColor: AppColors.line,
      labelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      unselectedLabelStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.text,
      linearTrackColor: AppColors.line,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.text,
      behavior: SnackBarBehavior.floating,
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.text, width: 1.5),
      ),
    ),
  );
}
