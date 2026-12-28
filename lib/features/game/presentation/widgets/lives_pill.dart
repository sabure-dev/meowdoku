import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/pets/pet_media_widgets.dart';
import '../../../../core/pets/pet_skin.dart';

/// White capsule showing remaining lives using the active [PetSkin] life icon.
class LivesPill extends StatelessWidget {
  const LivesPill({
    super.key,
    required this.lives,
    this.maxLives = 3,
    required this.skin,
  });

  final int lives;
  final int maxLives;
  final PetSkin skin;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < maxLives; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 4),
            LifeIconWidget(
              skin: skin,
              active: i < lives,
              size: 28,
            ),
          ],
        ],
      ),
    );
  }
}
