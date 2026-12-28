import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Shared typography, shadows, and Material theme for Meowdoku.
class AppTheme {
  const AppTheme._();

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadow,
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

  static ThemeData build() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFDE9537),
        surface: AppColors.surface,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
    );
  }
}
