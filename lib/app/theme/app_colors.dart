import 'package:material_ui/material_ui.dart';

/// Warm cozy color palette inspired by the Meowdoku reference.
class AppColors {
  const AppColors._();

  static const Color background = Color(0xFFF6EFEA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFFAF4EF);
  static const Color textPrimary = Color(0xFF6B4D44);
  static const Color textSecondary = Color(0xFF94746A);
  static const Color iconPrimary = Color(0xFF8C6A61);
  static const Color ruleCellEmpty = Color(0xFFF1E6DE);
  static const Color ruleCellCross = Color(0xFFCBB8AD);
  static const Color ruleCellHighlight = Color(0xFF8B6A60);
  static const Color shadow = Color(0x186B4D44);
  static const Color danger = Color(0xFFD95B5B);
  static const Color crossMark = Color(0xFFFFFFFF);

  /// Distinct, cozy pastel-saturated colors for puzzle regions `0..9`.
  static const List<Color> regionPalette = <Color>[
    Color(0xFFDE9537), // 0: Warm Amber
    Color(0xFFF4B1C6), // 1: Soft Rose
    Color(0xFFBA65A6), // 2: Orchid
    Color(0xFF87C572), // 3: Meadow Green
    Color(0xFF4FA29A), // 4: Teal
    Color(0xFF6BC0EF), // 5: Sky Blue
    Color(0xFF9D6E54), // 6: Cocoa Brown
    Color(0xFFEFDA7E), // 7: Butter Yellow
    Color(0xFF7959AE), // 8: Cozy Violet
    Color(0xFFE77D6B), // 9: Soft Coral (10x10)
  ];

  static Color regionColor(int regionId) {
    return regionPalette[regionId % regionPalette.length];
  }
}
