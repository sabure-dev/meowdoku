import 'package:material_ui/material_ui.dart';

import 'app_color_theme.dart';

/// Shared typography, shadows, and Material theme builder for Meowdoku.
class AppTheme {
  const AppTheme._();

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x186B4D44),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> subtleShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x126B4D44),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static ThemeData build([AppColorTheme theme = AppThemes.cream]) {
    final brightness = theme.isDark ? Brightness.dark : Brightness.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: theme.accent,
        brightness: brightness,
        surface: theme.surface,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: theme.background,
      cardColor: theme.surface,
      textTheme: base.textTheme.apply(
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
