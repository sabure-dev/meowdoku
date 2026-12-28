import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'pet_skin.dart';

/// Renders the active [PetSkin] head (raster PNG, vector SVG, or custom photo).
class PetHeadWidget extends StatelessWidget {
  const PetHeadWidget({
    super.key,
    required this.skin,
    this.size,
    this.useBoardHead = false,
  });

  final PetSkin skin;
  final double? size;
  final bool useBoardHead;

  @override
  Widget build(BuildContext context) {
    if (skin.hasCustomHead) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size != null ? size! * 0.28 : 999),
        child: Image.memory(
          skin.customHeadBytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }
    final asset = useBoardHead ? skin.effectiveBoardHeadAsset : skin.headAsset;
    if (asset.toLowerCase().endsWith('.png')) {
      return Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    }
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
    );
  }
}

/// Renders either an active or empty treat/life icon (SVG or custom photo).
class LifeIconWidget extends StatelessWidget {
  const LifeIconWidget({
    super.key,
    required this.skin,
    required this.active,
    this.size = 28,
  });

  final PetSkin skin;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (skin.hasCustomLife) {
      return Opacity(
        opacity: active ? 1.0 : 0.28,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.3),
          child: ColorFiltered(
            colorFilter: active
                ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                : const ColorFilter.matrix(<double>[
                    0.2126, 0.7152, 0.0722, 0, 0,
                    0.2126, 0.7152, 0.0722, 0, 0,
                    0.2126, 0.7152, 0.0722, 0, 0,
                    0, 0, 0, 1, 0,
                  ]),
            child: Image.memory(
              skin.customLifeBytes!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
        ),
      );
    }
    return SvgPicture.asset(
      active ? skin.lifeActiveAsset : skin.lifeEmptyAsset,
      width: size,
      height: size,
    );
  }
}
