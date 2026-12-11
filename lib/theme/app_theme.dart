import 'package:material_ui/material_ui.dart';

/// Colours sampled from the OrienQuest UI/UX drafts: deep cocoa outer
/// background, parchment-cream screens, brown ink and soft gold accents.
abstract final class AppColors {
  static const cocoa = Color(0xFF4E2C14);
  static const cocoaLight = Color(0xFF6B4226);
  static const cream = Color(0xFFF4E8D4);
  static const creamLight = Color(0xFFFBF5EA);
  static const parchment = Color(0xFFEFE0C6);
  static const line = Color(0xFFE0CBA8);
  static const ink = Color(0xFF4A2A12);
  static const inkSoft = Color(0xFF8A6038);
  static const gold = Color(0xFFD9AE62);
  static const goldLight = Color(0xFFF6E6C2);
  static const goldDeep = Color(0xFFB98835);
  static const glass = Color(0xFF8E7560);
  static const correct = Color(0xFF2F8A62);
  static const correctLight = Color(0xFFDDF1E6);
  static const wrong = Color(0xFFC9453B);
  static const wrongLight = Color(0xFFF8DEDA);
  static const heart = Color(0xFFE0524A);
  static const flame = Color(0xFFF08A2C);
}

abstract final class AppText {
  /// Serif display face used for titles such as "Study Notes".
  static const serif = 'serif';
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.goldDeep,
    brightness: Brightness.light,
    primary: AppColors.cocoaLight,
    secondary: AppColors.gold,
    surface: AppColors.cream,
    onSurface: AppColors.ink,
    error: AppColors.wrong,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    splashFactory: InkSparkle.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.creamLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
      ),
      hintStyle: const TextStyle(color: AppColors.inkSoft),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(color: AppColors.goldLight),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
