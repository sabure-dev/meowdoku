import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/pets/pet_skin.dart';

/// Docked top tab on the board showing one pet silhouette per region color.
///
/// Found regions transform from a tinted silhouette into the full [PetSkin]
/// head with a small region-colored dot badge.
class PetTrackerTab extends StatelessWidget {
  const PetTrackerTab({
    super.key,
    required this.regionCount,
    required this.completedRegions,
    required this.skin,
  });

  final int regionCount;
  final Set<int> completedRegions;
  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final iconSize = regionCount >= 9 ? 23.0 : (regionCount >= 7 ? 26.0 : 28.0);
    // Order silhouettes so completed regions appear cleanly first, matching the
    // cozy visual feedback in the reference screenshot.
    final orderedRegions = <int>[
      ...List<int>.generate(regionCount, (i) => i)
          .where((id) => completedRegions.contains(id)),
      ...List<int>.generate(regionCount, (i) => i)
          .where((id) => !completedRegions.contains(id)),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        boxShadow: <BoxShadow>[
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
              size: iconSize,
              skin: skin,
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
    required this.size,
    required this.skin,
  });

  final int regionId;
  final bool isCompleted;
  final double size;
  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.regionColor(regionId);
    if (!isCompleted) {
      return SizedBox(
        width: size,
        height: size,
        child: SvgPicture.asset(
          skin.silhouetteAsset,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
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
              child: SvgPicture.asset(
                skin.headAsset,
                width: size + 1,
                height: size + 1,
              ),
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
