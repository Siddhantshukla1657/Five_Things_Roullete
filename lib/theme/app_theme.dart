import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Builds the fairground booth dark theme for Five Things Roulette.
ThemeData buildAppTheme() {
  const colorScheme = ColorScheme.dark(
    primary: AppColors.arcadeRed,
    onPrimary: AppColors.chalk,
    secondary: AppColors.lamp,
    onSecondary: AppColors.ink,
    surface: AppColors.window,
    onSurface: AppColors.chalk,
    error: AppColors.flag,
    onError: AppColors.ink,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: AppTypography.bodyFamily,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.felt,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.felt,
      foregroundColor: AppColors.chalk,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.brass),
    ),
    cardTheme: CardThemeData(
      color: AppColors.window,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: AppColors.brass, width: 2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.arcadeRed,
        foregroundColor: AppColors.chalk,
        disabledBackgroundColor: AppColors.window,
        disabledForegroundColor: AppColors.sage,
        minimumSize: const Size(0, AppConstraints.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.ticket),
          side: const BorderSide(color: AppColors.ink, width: 2.5),
        ),
        textStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.chalk,
        backgroundColor: AppColors.window,
        side: const BorderSide(color: AppColors.brass, width: 2),
        minimumSize: const Size(0, AppConstraints.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.ticket),
        ),
        textStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.window,
      contentTextStyle: const TextStyle(color: AppColors.chalk),
      actionTextColor: AppColors.lamp,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        side: const BorderSide(color: AppColors.brass),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.window,
      hintStyle: const TextStyle(color: AppColors.sage),
      errorStyle: const TextStyle(color: AppColors.flag),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        borderSide: const BorderSide(color: AppColors.brass, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        borderSide: const BorderSide(color: AppColors.brass, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        borderSide: const BorderSide(color: AppColors.lamp, width: 2.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.ticket),
        borderSide: const BorderSide(color: AppColors.flag, width: 2),
      ),
    ),
  );
}
