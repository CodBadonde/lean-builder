import 'package:material_ui/material_ui.dart';

/// Colours borrowed from the shop floor: concrete, machine green, floor tape
/// and andon lights.
abstract final class AppColors {
  static const ink = Color(0xFF16211E);
  static const muted = Color(0xFF56625E);
  static const concrete = Color(0xFFE8ECEA);
  static const line = Color(0xFFCDD5D1);
  static const card = Colors.white;
  static const green = Color(0xFF0F5C46);
  static const greenTint = Color(0xFFDCEBE5);
  static const doneGreen = Color(0xFF1B7A3D);
  static const tape = Color(0xFFFFC21A);
  static const tapeTint = Color(0xFFFFF1C9);
  static const blue = Color(0xFF1F5FA6);
  static const amber = Color(0xFF9A5B00);
  static const red = Color(0xFFB3261E);
}

const displayFont = 'BarlowCondensed';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
    primary: AppColors.green,
    onPrimary: Colors.white,
    secondary: AppColors.tape,
    onSecondary: AppColors.ink,
    surface: AppColors.concrete,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.muted,
    outlineVariant: AppColors.line,
    error: AppColors.red,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Barlow');
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const buttonText = TextStyle(fontFamily: 'Barlow', fontSize: 17, fontWeight: FontWeight.w600);
  TextStyle display(double size) => TextStyle(
    fontFamily: displayFont,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.ink,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.concrete,
    textTheme: base.textTheme.copyWith(
      headlineLarge: display(38),
      headlineMedium: display(29),
      titleLarge: display(23),
      titleMedium: base.textTheme.titleMedium!.copyWith(letterSpacing: 0, fontSize: 17, fontWeight: FontWeight.w600),
      bodyLarge: base.textTheme.bodyLarge!.copyWith(letterSpacing: 0, fontSize: 17, height: 1.35),
      bodyMedium: base.textTheme.bodyMedium!.copyWith(letterSpacing: 0, fontSize: 15.5, height: 1.35),
      bodySmall: base.textTheme.bodySmall!.copyWith(letterSpacing: 0, fontSize: 14, color: AppColors.muted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.concrete,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: display(25),
    ),
    // Tall controls: people may be wearing gloves.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: shape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: shape,
        textStyle: buttonText,
        side: const BorderSide(color: AppColors.green, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
        textStyle: buttonText.copyWith(fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(16),
      helperMaxLines: 3,
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.muted),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontFamily: 'Barlow', fontSize: 16, color: Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.tape,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
  );
}
