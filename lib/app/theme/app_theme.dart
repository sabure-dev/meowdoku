import 'package:material_ui/material_ui.dart';

import 'app_color_theme.dart';

/// Shared typography, shadows, and Material theme builder for Meowdoku.
class AppTheme {
  const AppTheme._();

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x165E4036),
      blurRadius: 0,
      offset: Offset(0, 3),
    ),
    BoxShadow(
      color: Color(0x0E5E4036),
      blurRadius: 12,
      offset: Offset(0, 5),
    ),
  ];

  static const List<BoxShadow> subtleShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x145E4036),
      blurRadius: 0,
      offset: Offset(0, 2),
    ),
  ];

  static ThemeData build([AppColorTheme theme = AppThemes.cream]) {
    final brightness = theme.isDark ? Brightness.dark : Brightness.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Nunito',
      colorScheme: ColorScheme.fromSeed(
        seedColor: theme.accent,
        brightness: brightness,
        surface: theme.surface,
      ).copyWith(
        primary: theme.accent,
        surface: theme.surface,
        surfaceContainerHighest: theme.surfaceSoft,
        onSurface: theme.textPrimary,
        onSurfaceVariant: theme.textSecondary,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: theme.background,
      cardColor: theme.surface,
      dialogTheme: DialogThemeData(
        backgroundColor: theme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: theme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: theme.isDark
            ? const Color(0xFF423750)
            : const Color(0xFF5A403A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textTheme: base.textTheme
          .apply(
            fontFamily: 'Nunito',
            bodyColor: theme.textPrimary,
            displayColor: theme.textPrimary,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme.textPrimary,
      ),
    );
  }
}
