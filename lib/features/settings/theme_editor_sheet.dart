import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_color_theme.dart';
import 'app_settings_controller.dart';

/// Bottom sheet for choosing a built-in theme or creating a custom one.
class ThemeEditorSheet extends StatefulWidget {
  const ThemeEditorSheet({
    super.key,
    required this.settings,
  });

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ThemeEditorSheet(settings: settings),
    );
  }

  @override
  State<ThemeEditorSheet> createState() => _ThemeEditorSheetState();
}

class _ThemeEditorSheetState extends State<ThemeEditorSheet> {
  static const List<Color> _bgOptions = <Color>[
    Color(0xFFF6EFEA),
    Color(0xFFEDF4EC),
    Color(0xFFEAF2FA),
    Color(0xFFF7ECF5),
    Color(0xFFFDF3DC),
    Color(0xFF211D28),
    Color(0xFF1E292B),
  ];

  static const List<Color> _accentOptions = <Color>[
    Color(0xFFDE9537),
    Color(0xFFE46D8A),
    Color(0xFF69A866),
    Color(0xFF4F93D6),
    Color(0xFF8B6EC4),
    Color(0xFFE47F55),
  ];

  late Color _customBg;
  late Color _customAccent;
  late RegionPalettePreset _customPalette;

  @override
  void initState() {
    super.initState();
    final existing = widget.settings.customTheme;
    _customBg = existing?.background ?? _bgOptions.first;
    _customAccent = existing?.accent ?? _accentOptions.first;
    _customPalette = existing?.palettePreset ?? RegionPalettePreset.classic;
  }

  bool _isDarkColor(Color color) {
    return color.computeLuminance() < 0.35;
  }

  Future<void> _applyCustomTheme() async {
    final dark = _isDarkColor(_customBg);
    final custom = AppColorTheme(
      id: 'custom',
      name: 'Своя тема',
      background: _customBg,
      surface: dark ? const Color(0xFF2E2A36) : Colors.white,
      surfaceSoft: dark
          ? const Color(0xFF3A3445)
          : Color.lerp(_customBg, Colors.white, 0.55)!,
      textPrimary: dark ? const Color(0xFFF5ECE6) : const Color(0xFF4F3E3A),
      textSecondary: dark ? const Color(0xFFC2B3C9) : const Color(0xFF7D6B65),
      accent: _customAccent,
      isDark: dark,
      palettePreset: _customPalette,
    );
    await widget.settings.saveCustomTheme(custom);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final activeTheme = widget.settings.activeTheme;
        final allThemes = <AppColorTheme>[
          ...AppThemes.builtIn,
          if (widget.settings.customTheme != null) widget.settings.customTheme!,
        ];

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: activeTheme.textSecondary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Темы оформления',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: activeTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    for (final theme in allThemes)
                      _ThemeChip(
                        theme: theme,
                        selected: activeTheme.id == theme.id,
                        onTap: () => widget.settings.setSelectedThemeId(theme.id),
                      ),
                  ],
                ),
                const Divider(height: 28),
                Text(
                  'Создать свою тему',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: activeTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Фон',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: activeTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final c in _bgOptions)
                      _ColorDot(
                        color: c,
                        selected: _customBg.toARGB32() == c.toARGB32(),
                        onTap: () => setState(() => _customBg = c),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Акцент',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: activeTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final c in _accentOptions)
                      _ColorDot(
                        color: c,
                        selected: _customAccent.toARGB32() == c.toARGB32(),
                        onTap: () => setState(() => _customAccent = c),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Палитра клеток',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: activeTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final preset in RegionPalettePreset.values)
                      ChoiceChip(
                        label: Text(preset.labelRu),
                        selected: _customPalette == preset,
                        onSelected: (_) =>
                            setState(() => _customPalette = preset),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _customAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _applyCustomTheme,
                    child: const Text(
                      'Применить свою тему',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final AppColorTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? theme.accent : theme.textSecondary.withValues(alpha: 0.25),
              width: selected ? 2.4 : 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: theme.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                theme.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? const Color(0xFFDE9537) : const Color(0x44000000),
            width: selected ? 3 : 1.2,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: 18,
                color: color.computeLuminance() < 0.4
                    ? Colors.white
                    : const Color(0xFF4F3E3A),
              )
            : null,
      ),
    );
  }
}
