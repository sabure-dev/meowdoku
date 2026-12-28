import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/pets/pet_media_widgets.dart';
import '../../core/pets/pet_skin.dart';
import '../achievements/achievements.dart';
import '../settings/app_settings_controller.dart';
import 'custom_pet_editor.dart';

/// Modal sheet letting players choose a built-in pet or upload their own photo.
class PetCollectionSheet extends StatelessWidget {
  const PetCollectionSheet({
    super.key,
    required this.settings,
    this.feedback,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings, {
    FeedbackService? feedback,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          PetCollectionSheet(settings: settings, feedback: feedback),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final activeId = settings.selectedSkinId;
        final custom = settings.customSkin;
        final skins = <PetSkin>[
          ...PetSkins.all,
          ?custom,
        ];

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.ruleCellEmpty,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Питомцы',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Выберите готового питомца или загрузите своё фото',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                _RandomCatMixCard(
                  selected: activeId == PetSkins.randomCats.id,
                  onTap: () {
                    settings.setSelectedSkinId(PetSkins.randomCats.id);
                    feedback?.previewPetVoice('cat');
                  },
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: skins.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 108,
                  ),
                  itemBuilder: (context, index) {
                    final skin = skins[index];
                    final unlocked = skin.id == 'custom' ||
                        settings.isSkinUnlocked(skin.id);
                    final hint = unlocked
                        ? null
                        : Achievements.unlockHintForSkin(skin.id);
                    return _PetCard(
                      skin: skin,
                      selected: skin.id == activeId,
                      unlocked: unlocked,
                      lockHint: hint,
                      onTap: () {
                        if (unlocked) {
                          settings.setSelectedSkinId(skin.id);
                          feedback?.previewPetVoice(skin.id);
                        } else {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Чтобы открыть «${skin.displayName}»: $hint',
                                ),
                              ),
                            );
                        }
                      },
                    );
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: Color(0xFFDE9537)),
                      foregroundColor: const Color(0xFFDE9537),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      CustomPetEditorSheet.show(context, settings);
                    },
                    icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                    label: Text(
                      custom == null
                          ? 'Загрузить своего питомца (фото)'
                          : 'Изменить своего питомца',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RandomCatMixCard extends StatelessWidget {
  const _RandomCatMixCard({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: selected
            ? cs.primary.withValues(alpha: 0.16)
            : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? cs.primary : Colors.transparent,
          width: 2.2,
        ),
        boxShadow: selected ? AppTheme.subtleShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                const SizedBox(
                  width: 58,
                  height: 58,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          PetHeadWidget(
                            skin: PetSkins.cat,
                            size: 27,
                            useBoardHead: true,
                          ),
                          SizedBox(width: 2),
                          PetHeadWidget(
                            skin: PetSkins.gingerCat,
                            size: 27,
                            useBoardHead: true,
                          ),
                        ],
                      ),
                      SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          PetHeadWidget(
                            skin: PetSkins.calico,
                            size: 27,
                            useBoardHead: true,
                          ),
                          SizedBox(width: 2),
                          PetHeadWidget(
                            skin: PetSkins.british,
                            size: 27,
                            useBoardHead: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Микс котиков',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: cs.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            Icons.shuffle_rounded,
                            size: 16,
                            color: cs.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Случайный котик на каждую клетку без повторов подряд',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: Color(0xFFDE9537),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({
    required this.skin,
    required this.selected,
    required this.unlocked,
    this.lockHint,
    required this.onTap,
  });

  final PetSkin skin;
  final bool selected;
  final bool unlocked;
  final String? lockHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: selected
            ? cs.primary.withValues(alpha: 0.16)
            : (unlocked
                  ? cs.surfaceContainerHighest
                  : cs.surfaceContainerHighest.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? cs.primary : Colors.transparent,
          width: 2.2,
        ),
        boxShadow: selected ? AppTheme.subtleShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              Center(
                child: Opacity(
                  opacity: unlocked ? 1.0 : 0.48,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          PetHeadWidget(skin: skin, size: 46),
                          const SizedBox(width: 6),
                          LifeIconWidget(skin: skin, active: true, size: 22),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        skin.displayName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!unlocked && lockHint != null)
                        Text(
                          lockHint!,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              if (selected)
                const Positioned(
                  right: 8,
                  top: 8,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: Color(0xFFDE9537),
                  ),
                )
              else if (!unlocked)
                const Positioned(
                  right: 8,
                  top: 8,
                  child: Icon(
                    Icons.lock_rounded,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
