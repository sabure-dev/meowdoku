import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';

/// Compact comfort toolbar beneath the game board.
class GameToolbar extends StatelessWidget {
  const GameToolbar({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.autoCrossEnabled,
    required this.softMode,
    required this.onUndo,
    required this.onRedo,
    required this.onClearCrosses,
    required this.onRestart,
    required this.onToggleAutoCross,
    required this.onToggleSoftMode,
  });

  final bool canUndo;
  final bool canRedo;
  final bool autoCrossEnabled;
  final bool softMode;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClearCrosses;
  final VoidCallback onRestart;
  final VoidCallback onToggleAutoCross;
  final VoidCallback onToggleSoftMode;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: _ToolButton(
                  icon: Icons.undo_rounded,
                  label: 'Отмена',
                  enabled: canUndo,
                  onTap: onUndo,
                ),
              ),
              Expanded(
                child: _ToolButton(
                  icon: Icons.redo_rounded,
                  label: 'Повтор',
                  enabled: canRedo,
                  onTap: onRedo,
                ),
              ),
              Expanded(
                child: _ToolButton(
                  icon: Icons.clear_all_rounded,
                  label: 'Очистить X',
                  enabled: true,
                  onTap: onClearCrosses,
                ),
              ),
              Expanded(
                child: _ToolButton(
                  icon: Icons.refresh_rounded,
                  label: 'Заново',
                  enabled: true,
                  onTap: onRestart,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            _ModeChip(
              label: 'Авто-X',
              active: autoCrossEnabled,
              onTap: onToggleAutoCross,
            ),
            _ModeChip(
              label: softMode ? 'Мягкий режим: вкл' : 'Мягкий режим: выкл',
              active: softMode,
              onTap: onToggleSoftMode,
            ),
          ],
        ),
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled
        ? AppColors.iconPrimary
        : AppColors.iconPrimary.withValues(alpha: 0.35);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFFEAD7C9) : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                active ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 14,
                color: AppColors.iconPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
