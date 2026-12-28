import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/pets/animated_pet_head.dart';
import '../../../../core/pets/pet_media_widgets.dart';
import '../../../../core/pets/pet_skin.dart';

/// Victory dialog shown when all pets are placed correctly.
class VictoryDialog extends StatelessWidget {
  const VictoryDialog({
    super.key,
    required this.level,
    required this.score,
    required this.mistakes,
    required this.skin,
    required this.onNextLevel,
    required this.onReplay,
    this.onShare,
    this.rewardLabel,
  });

  final int level;
  final int score;
  final int mistakes;
  final PetSkin skin;
  final VoidCallback onNextLevel;
  final VoidCallback onReplay;
  final VoidCallback? onShare;
  final String? rewardLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedPetHead(
              skin: skin,
              size: 76,
              seed: 2,
              enablePoke: true,
            ),
            const SizedBox(height: 12),
            Text(
              'Уровень $level пройден!',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              mistakes == 0
                  ? 'Идеально, без единой ошибки!'
                  : 'Ошибок: $mistakes',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Очки: $score',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (rewardLabel != null) ...<Widget>[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBC2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  rewardLabel!,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFB36E18),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDE9537),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onNextLevel,
                child: const Text(
                  'Следующий уровень',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (onShare != null) ...<Widget>[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: onShare,
                icon: const Icon(
                  Icons.share_rounded,
                  size: 18,
                  color: Color(0xFFDE9537),
                ),
                label: const Text(
                  'Поделиться результатом',
                  style: TextStyle(
                    color: Color(0xFFDE9537),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: onReplay,
              child: const Text(
                'Пройти ещё раз',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Defeat dialog shown when all lives/treats are spent.
class DefeatDialog extends StatelessWidget {
  const DefeatDialog({
    super.key,
    required this.skin,
    required this.onContinue,
    required this.onRestart,
  });

  final PetSkin skin;
  final VoidCallback onContinue;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            LifeIconWidget(skin: skin, active: false, size: 64),
            const SizedBox(height: 12),
            Text(
              skin.emptyTitle,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Можно пополнить ${skin.lifeLabel} и продолжить с этого места или начать заново.',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFDE9537),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onContinue,
                child: Text(
                  skin.refillLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRestart,
              child: const Text(
                'Начать уровень заново',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
