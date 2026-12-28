import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/pets/pet_media_widgets.dart';
import '../../../../core/pets/pet_skin.dart';

/// Compact 3-card rules banner with mini 3x3 diagrams matching the reference.
class RulesBanner extends StatelessWidget {
  const RulesBanner({
    super.key,
    required this.skin,
  });

  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
          Expanded(
            child: _RuleCard(
              skin: skin,
              label: skin.ruleOnePerColor,
              petRow: 1,
              petCol: 2,
              crossCells: const <(int, int)>{
                (0, 0),
                (0, 1),
                (0, 2),
                (1, 0),
                (2, 0),
                (2, 1),
              },
              colorCells: const <(int, int)>{
                (0, 0),
                (0, 1),
                (0, 2),
                (1, 0),
                (2, 0),
                (2, 1),
              },
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _RuleCard(
              skin: skin,
              label: skin.ruleOnePerLine,
              petRow: 0,
              petCol: 1,
              crossCells: const <(int, int)>{
                (0, 0),
                (0, 2),
                (1, 1),
                (2, 1),
              },
              colorCells: const <(int, int)>{
                (0, 0),
                (0, 2),
                (1, 1),
                (2, 1),
              },
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _RuleCard(
              skin: skin,
              label: skin.ruleNoTouching,
              petRow: 1,
              petCol: 1,
              crossCells: const <(int, int)>{
                (0, 0),
                (0, 1),
                (0, 2),
                (1, 0),
                (1, 2),
                (2, 0),
                (2, 1),
                (2, 2),
              },
              colorCells: const <(int, int)>{
                (0, 0),
                (0, 1),
                (0, 2),
                (1, 0),
                (1, 2),
                (2, 0),
                (2, 1),
                (2, 2),
              },
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.skin,
    required this.label,
    required this.petRow,
    required this.petCol,
    required this.crossCells,
    required this.colorCells,
  });

  final PetSkin skin;
  final String label;
  final int petRow;
  final int petCol;
  final Set<(int, int)> crossCells;
  final Set<(int, int)> colorCells;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          _MiniRuleGrid(
            skin: skin,
            petRow: petRow,
            petCol: petCol,
            crossCells: crossCells,
            colorCells: colorCells,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.18,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniRuleGrid extends StatelessWidget {
  const _MiniRuleGrid({
    required this.skin,
    required this.petRow,
    required this.petCol,
    required this.crossCells,
    required this.colorCells,
  });

  final PetSkin skin;
  final int petRow;
  final int petCol;
  final Set<(int, int)> crossCells;
  final Set<(int, int)> colorCells;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Column(
        children: <Widget>[
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: <Widget>[
                  for (var c = 0; c < 3; c++)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(0.8),
                        decoration: BoxDecoration(
                          color: (r == petRow && c == petCol)
                              ? const Color(0xFFE7DCD4)
                              : (colorCells.contains((r, c))
                                    ? AppColors.ruleCellHighlight
                                    : AppColors.ruleCellEmpty),
                          borderRadius: BorderRadius.circular(2.2),
                        ),
                        child: Center(
                          child: (r == petRow && c == petCol)
                              ? Padding(
                                  padding: const EdgeInsets.all(0.5),
                                  child: PetHeadWidget(skin: skin),
                                )
                              : (crossCells.contains((r, c))
                                    ? const Icon(
                                        Icons.close_rounded,
                                        size: 8.5,
                                        color: Colors.white,
                                      )
                                    : null),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
