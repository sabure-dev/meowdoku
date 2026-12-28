import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';

/// Top bar matching the reference: circular back button, level & score, settings.
class GameTopBar extends StatelessWidget {
  const GameTopBar({
    super.key,
    required this.level,
    required this.score,
    this.levelLabel = 'Уровень',
    this.onBack,
    this.onSettings,
  });

  final int level;
  final int score;
  final String levelLabel;
  final VoidCallback? onBack;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _CircleIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Назад',
          onTap: onBack,
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _StatCounter(label: levelLabel, value: '$level'),
              const SizedBox(width: 28),
              _StatCounter(label: 'Очки', value: '$score'),
            ],
          ),
        ),
        _CircleIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Настройки',
          onTap: onSettings,
        ),
      ],
    );
  }
}

class _StatCounter extends StatelessWidget {
  const _StatCounter({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        boxShadow: AppTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, color: AppColors.iconPrimary, size: 22),
          ),
        ),
      ),
    );
  }
}
