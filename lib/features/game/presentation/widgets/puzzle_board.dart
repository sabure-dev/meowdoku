import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/pets/pet_skin.dart';
import '../../domain/domain.dart';
import 'cross_painter.dart';
import 'pet_tracker_tab.dart';

/// Adaptive square Meowdoku board with docked [PetTrackerTab].
class PuzzleBoard extends StatelessWidget {
  const PuzzleBoard({
    super.key,
    required this.puzzle,
    required this.pets,
    required this.crosses,
    required this.skin,
    this.onCellTap,
  });

  final Puzzle puzzle;
  final Set<CellCoord> pets;
  final Set<CellCoord> crosses;
  final PetSkin skin;
  final void Function(CellCoord coord)? onCellTap;

  @override
  Widget build(BuildContext context) {
    final completedRegions = <int>{
      for (final pet in pets) puzzle.regionAtCoord(pet),
    };

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 34),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.softShadow,
            ),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = puzzle.size;
                  final gap = size >= 9 ? 2.8 : (size >= 7 ? 3.5 : 4.5);
                  final radius = size >= 9 ? 6.0 : (size >= 7 ? 8.0 : 10.0);

                  return Column(
                    children: <Widget>[
                      for (var r = 0; r < size; r++) ...<Widget>[
                        if (r > 0) SizedBox(height: gap),
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              for (var c = 0; c < size; c++) ...<Widget>[
                                if (c > 0) SizedBox(width: gap),
                                Expanded(
                                  child: _BoardTile(
                                    coord: CellCoord(r, c),
                                    color: AppColors.regionColor(
                                      puzzle.regionAt(r, c),
                                    ),
                                    radius: radius,
                                    hasPet: pets.contains(CellCoord(r, c)),
                                    hasCross: crosses.contains(CellCoord(r, c)),
                                    skin: skin,
                                    onTap: onCellTap,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        PetTrackerTab(
          regionCount: puzzle.size,
          completedRegions: completedRegions,
          skin: skin,
        ),
      ],
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({
    required this.coord,
    required this.color,
    required this.radius,
    required this.hasPet,
    required this.hasCross,
    required this.skin,
    this.onTap,
  });

  final CellCoord coord;
  final Color color;
  final double radius;
  final bool hasPet;
  final bool hasCross;
  final PetSkin skin;
  final void Function(CellCoord coord)? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null ? null : () => onTap!(coord),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: hasPet
            ? Padding(
                padding: EdgeInsets.all(radius * 0.35),
                child: SvgPicture.asset(skin.headAsset),
              )
            : (hasCross
                  ? const SizedBox.expand(
                      child: CustomPaint(painter: CrossMarkPainter()),
                    )
                  : const SizedBox.expand()),
      ),
    );
  }
}
