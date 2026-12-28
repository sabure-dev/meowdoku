import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_color_theme.dart';
import '../../../../core/pets/pet_media_widgets.dart';
import '../../../../core/pets/pet_skin.dart';

/// Docked top tab on the board showing one pet silhouette per region color.
class PetTrackerTab extends StatelessWidget {
  const PetTrackerTab({
    super.key,
    required this.regionCount,
    required this.completedRegions,
    required this.skin,
    this.colorTheme = AppThemes.cream,
    this.regionPetCounts,
    this.petsPerRegion = 1,
  });

  final int regionCount;
  final Set<int> completedRegions;
  final PetSkin skin;
  final AppColorTheme colorTheme;
  final Map<int, int>? regionPetCounts;
  final int petsPerRegion;

  /// Exact icon size for a given [regionCount], shared with [PuzzleBoard]
  /// so the tab never overlaps the top row of colored tiles.
  static double iconSizeFor(int regionCount) {
    if (regionCount >= 10) return 21.0;
    if (regionCount >= 9) return 23.0;
    if (regionCount >= 7) return 26.0;
    return 28.0;
  }

  /// Exact total height of the tracker tab (icon + vertical padding).
  static double heightFor(int regionCount) {
    return iconSizeFor(regionCount) + 14.0;
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = iconSizeFor(regionCount);
    final orderedRegions = <int>[
      ...List<int>.generate(regionCount, (i) => i)
          .where((id) => completedRegions.contains(id)),
      ...List<int>.generate(regionCount, (i) => i)
          .where((id) => !completedRegions.contains(id)),
    ];

    return Container(
      height: heightFor(regionCount),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        color: colorTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x106B4D44),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < orderedRegions.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 2),
            _TrackerSlot(
              regionId: orderedRegions[i],
              isCompleted: completedRegions.contains(orderedRegions[i]),
              petCount: regionPetCounts?[orderedRegions[i]] ?? 0,
              petsPerRegion: petsPerRegion,
              size: iconSize,
              skin: skin,
              colorTheme: colorTheme,
            ),
          ],
        ],
      ),
    );
  }
}

class _TrackerSlot extends StatelessWidget {
  const _TrackerSlot({
    required this.regionId,
    required this.isCompleted,
    this.petCount = 0,
    this.petsPerRegion = 1,
    required this.size,
    required this.skin,
    required this.colorTheme,
  });

  final int regionId;
  final bool isCompleted;
  final int petCount;
  final int petsPerRegion;
  final double size;
  final PetSkin skin;
  final AppColorTheme colorTheme;

  @override
  Widget build(BuildContext context) {
    final color = colorTheme.regionColor(regionId);
    if (!isCompleted) {
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            skin.hasCustomHead
                ? Container(
                    width: size * 0.72,
                    height: size * 0.72,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(size * 0.24),
                    ),
                  )
                : SvgPicture.asset(
                    skin.silhouetteAsset,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
            if (petsPerRegion > 1 && petCount > 0)
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  child: Center(
                    child: Text(
                      '$petCount',
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('done_${skin.id}_$regionId'),
      tween: Tween<double>(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: SizedBox(
        width: size + 2,
        height: size + 2,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Center(
              child: PetHeadWidget(skin: skin, size: size + 1),
            ),
            Positioned(
              right: -1,
              bottom: 0,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
