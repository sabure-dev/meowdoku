import 'package:material_ui/material_ui.dart';

/// Region color mood presets available in themes and the custom theme editor.
enum RegionPalettePreset {
  classic('Классика'),
  pastel('Пастель'),
  warm('Тёплая'),
  cool('Холодная'),
  vibrant('Яркая');

  const RegionPalettePreset(this.labelRu);

  final String labelRu;

  List<Color> get colors => switch (this) {
    RegionPalettePreset.classic => const <Color>[
      Color(0xFFDE9537),
      Color(0xFFF4B1C6),
      Color(0xFFBA65A6),
      Color(0xFF87C572),
      Color(0xFF4FA29A),
      Color(0xFF6BC0EF),
      Color(0xFF9D6E54),
      Color(0xFFEFDA7E),
      Color(0xFF7959AE),
      Color(0xFFE77D6B),
    ],
    RegionPalettePreset.pastel => const <Color>[
      Color(0xFFF2BE8B),
      Color(0xFFF7C5D6),
      Color(0xFFCDA0D9),
      Color(0xFFA7D99C),
      Color(0xFF88CFC7),
      Color(0xFF99D3F5),
      Color(0xFFC4A48E),
      Color(0xFFF5E69C),
      Color(0xFFA899DC),
      Color(0xFFF2A59B),
    ],
    RegionPalettePreset.warm => const <Color>[
      Color(0xFFE4844A),
      Color(0xFFF2A7B0),
      Color(0xFFC9788C),
      Color(0xFFB5BE6A),
      Color(0xFF8EB08C),
      Color(0xFFD69F66),
      Color(0xFF9B6A56),
      Color(0xFFF1CF6B),
      Color(0xFFA36E8A),
      Color(0xFFE26D5C),
    ],
    RegionPalettePreset.cool => const <Color>[
      Color(0xFF6BA8D9),
      Color(0xFFA8B5E8),
      Color(0xFF8E7CC3),
      Color(0xFF66B8A6),
      Color(0xFF4D949E),
      Color(0xFF6BC5E8),
      Color(0xFF7C8EA6),
      Color(0xFF9FD3C7),
      Color(0xFF6E72B8),
      Color(0xFF88AEDD),
    ],
    RegionPalettePreset.vibrant => const <Color>[
      Color(0xFFF2992E),
      Color(0xFFF06CA5),
      Color(0xFFA453B8),
      Color(0xFF62C462),
      Color(0xFF2FA89B),
      Color(0xFF39B0F5),
      Color(0xFFA66B46),
      Color(0xFFF2CF43),
      Color(0xFF7353D9),
      Color(0xFFEF6455),
    ],
  };
}

/// Complete visual theme for Meowdoku (built-in or user-created).
class AppColorTheme {
  const AppColorTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.surface,
    required this.surfaceSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.isDark,
    this.palettePreset = RegionPalettePreset.classic,
  });

  factory AppColorTheme.fromJson(Map<String, Object?> json) {
    final presetName = json['palette'] as String? ?? 'classic';
    final preset = RegionPalettePreset.values.firstWhere(
      (p) => p.name == presetName,
      orElse: () => RegionPalettePreset.classic,
    );
    return AppColorTheme(
      id: json['id']! as String,
      name: json['name']! as String,
      background: Color(json['background']! as int),
      surface: Color(json['surface']! as int),
      surfaceSoft: Color(json['surfaceSoft']! as int),
      textPrimary: Color(json['textPrimary']! as int),
      textSecondary: Color(json['textSecondary']! as int),
      accent: Color(json['accent']! as int),
      isDark: json['isDark'] as bool? ?? false,
      palettePreset: preset,
    );
  }

  final String id;
  final String name;
  final Color background;
  final Color surface;
  final Color surfaceSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final bool isDark;
  final RegionPalettePreset palettePreset;

  Color regionColor(int regionId) {
    final colors = palettePreset.colors;
    return colors[regionId % colors.length];
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'background': background.toARGB32(),
    'surface': surface.toARGB32(),
    'surfaceSoft': surfaceSoft.toARGB32(),
    'textPrimary': textPrimary.toARGB32(),
    'textSecondary': textSecondary.toARGB32(),
    'accent': accent.toARGB32(),
    'isDark': isDark,
    'palette': palettePreset.name,
  };
}

/// Built-in cozy color themes.
class AppThemes {
  const AppThemes._();

  static const AppColorTheme cream = AppColorTheme(
    id: 'cream',
    name: 'Крем',
    background: Color(0xFFF6EFEA),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFFAF4EF),
    textPrimary: Color(0xFF6B4D44),
    textSecondary: Color(0xFF94746A),
    accent: Color(0xFFDE9537),
    isDark: false,
    palettePreset: RegionPalettePreset.classic,
  );

  static const AppColorTheme lavender = AppColorTheme(
    id: 'lavender',
    name: 'Лаванда',
    background: Color(0xFFF2EEFA),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFF7F4FC),
    textPrimary: Color(0xFF4D426B),
    textSecondary: Color(0xFF7B6E99),
    accent: Color(0xFF8B6EC4),
    isDark: false,
    palettePreset: RegionPalettePreset.pastel,
  );

  static const AppColorTheme matcha = AppColorTheme(
    id: 'matcha',
    name: 'Матча',
    background: Color(0xFFEDF4EC),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFF4F9F3),
    textPrimary: Color(0xFF3E5940),
    textSecondary: Color(0xFF6A856C),
    accent: Color(0xFF69A866),
    isDark: false,
    palettePreset: RegionPalettePreset.cool,
  );

  static const AppColorTheme peach = AppColorTheme(
    id: 'peach',
    name: 'Персик',
    background: Color(0xFFFDF0E7),
    surface: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFFFF7F2),
    textPrimary: Color(0xFF6E463B),
    textSecondary: Color(0xFF9E6E61),
    accent: Color(0xFFE47F55),
    isDark: false,
    palettePreset: RegionPalettePreset.warm,
  );

  static const AppColorTheme night = AppColorTheme(
    id: 'night',
    name: 'Ночь',
    background: Color(0xFF211D28),
    surface: Color(0xFF2E2837),
    surfaceSoft: Color(0xFF3A3245),
    textPrimary: Color(0xFFF5ECE6),
    textSecondary: Color(0xFFC2B3C9),
    accent: Color(0xFFF0A94E),
    isDark: true,
    palettePreset: RegionPalettePreset.classic,
  );

  static const List<AppColorTheme> builtIn = <AppColorTheme>[
    cream,
    lavender,
    matcha,
    peach,
    night,
  ];

  static AppColorTheme byId(String id, {AppColorTheme? customTheme}) {
    if (customTheme != null && id == customTheme.id) return customTheme;
    return builtIn.firstWhere((t) => t.id == id, orElse: () => cream);
  }
}
