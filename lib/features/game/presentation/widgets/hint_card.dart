import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../domain/domain.dart';

/// Shared logical hint card with high-contrast target/evidence legend.
class HintCard extends StatelessWidget {
  const HintCard({
    super.key,
    required this.hint,
    required this.onClose,
    this.isNudgeOnly = false,
    this.onReveal,
  });

  final HintSuggestion hint;
  final VoidCallback onClose;
  final bool isNudgeOnly;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    final isPlace = hint.kind == HintKind.placePet;
    final isWrongCross = hint.kind == HintKind.wrongCross;
    final targetColor = isNudgeOnly
        ? const Color(0xFFDE9537)
        : (isPlace
              ? const Color(0xFF1B8A4E)
              : (isWrongCross
                    ? const Color(0xFFD97706)
                    : const Color(0xFFC62828)));

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: targetColor.withValues(alpha: 0.45)),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isWrongCross && !isNudgeOnly
                    ? Icons.warning_amber_rounded
                    : Icons.lightbulb_rounded,
                color: targetColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isNudgeOnly ? hint.nudgeRu : hint.messageRu,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 28, right: 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: isNudgeOnly
                  ? <Widget>[
                      const _LegendItem(
                        borderColor: Color(0xFF3B241E),
                        label: 'область для анализа',
                      ),
                      if (onReveal != null)
                        TextButton.icon(
                          onPressed: onReveal,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: const Color(0xFFDE9537)
                                .withValues(alpha: 0.14),
                          ),
                          icon: const Icon(
                            Icons.visibility_rounded,
                            size: 14,
                            color: Color(0xFFB3701E),
                          ),
                          label: const Text(
                            'Показать шаг',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB3701E),
                            ),
                          ),
                        ),
                    ]
                  : <Widget>[
                      _LegendItem(
                        borderColor: targetColor,
                        label: isPlace
                            ? 'сюда питомца'
                            : (isWrongCross ? 'убрать этот X' : 'сюда X'),
                        icon: isPlace
                            ? Icons.pets_rounded
                            : (isWrongCross
                                  ? Icons.undo_rounded
                                  : Icons.close_rounded),
                      ),
                      const _LegendItem(
                        borderColor: Color(0xFF3B241E),
                        label: 'причина (клетки-опора)',
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.borderColor,
    required this.label,
    this.icon,
  });

  final Color borderColor;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 2),
          ),
          child: icon != null
              ? Icon(icon, size: 9, color: borderColor)
              : null,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
