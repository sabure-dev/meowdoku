import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';

/// Compact 4-button toolbar beneath the game board.
class GameToolbar extends StatelessWidget {
  const GameToolbar({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
    required this.onHint,
    required this.onRestart,
    this.noteMode = false,
    this.onToggleNote,
  });

  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onHint;
  final VoidCallback onRestart;
  final bool noteMode;
  final VoidCallback? onToggleNote;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surface,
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
          if (onToggleNote != null)
            Expanded(
              child: _ToolButton(
                icon: noteMode
                    ? Icons.edit_note_rounded
                    : Icons.radio_button_unchecked_rounded,
                label: 'Черновик',
                enabled: true,
                accent: noteMode,
                onTap: onToggleNote!,
              ),
            ),
          Expanded(
            child: _ToolButton(
              icon: Icons.lightbulb_outline_rounded,
              label: 'Подсказка',
              enabled: true,
              accent: true,
              onTap: onHint,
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
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final baseColor = accent ? cs.primary : cs.onSurface;
    final color = enabled ? baseColor : baseColor.withValues(alpha: 0.35);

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
                  fontWeight: FontWeight.w700,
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
