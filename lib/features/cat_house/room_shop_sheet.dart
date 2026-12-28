import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../core/feedback/feedback_service.dart';
import '../settings/app_settings_controller.dart';
import 'cat_house_catalog.dart';

/// Tabbed cozy furniture & decor shop bottom sheet for **Кото-дом**.
class RoomShopSheet extends StatefulWidget {
  const RoomShopSheet({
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
      builder: (_) => RoomShopSheet(settings: settings, feedback: feedback),
    );
  }

  @override
  State<RoomShopSheet> createState() => _RoomShopSheetState();
}

class _RoomShopSheetState extends State<RoomShopSheet> {
  RoomSlot _slot = RoomSlot.window;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final theme = widget.settings.activeTheme;
        final items = CatHouseCatalog.forSlot(_slot);
        final equippedId = widget.settings.equippedItemFor(_slot);

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: <Widget>[
                      Text(
                        'Магазин уюта',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBC2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '🐾 ${widget.settings.paws}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB36E18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: RoomSlot.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final s = RoomSlot.values[i];
                      final selected = s == _slot;
                      return ChoiceChip(
                        avatar: Icon(
                          s.icon,
                          size: 16,
                          color: selected ? Colors.white : theme.textPrimary,
                        ),
                        label: Text(
                          s.labelRu,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : theme.textPrimary,
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFFDE9537),
                        backgroundColor: theme.surfaceSoft,
                        showCheckmark: false,
                        side: BorderSide.none,
                        onSelected: (_) => setState(() => _slot = s),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final item = items[i];
                      final owned = widget.settings.ownsRoomItem(item.id);
                      final isMultiSlot = item.slot == RoomSlot.toy ||
                          (item.slot == RoomSlot.plant &&
                              item.id != 'plant_none');
                      final equipped = item.slot == RoomSlot.toy
                          ? widget.settings.isToyEquipped(item.id)
                          : (item.slot == RoomSlot.plant
                                ? widget.settings.isPlantEquipped(item.id)
                                : item.id == equippedId);
                      final canAfford = widget.settings.paws >= item.price;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: equipped
                              ? const Color(0xFFFFF2DF)
                              : theme.surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: equipped
                                ? const Color(0xFFDE9537)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 50,
                              height: 50,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: item.previewAsset != null
                                    ? const Color(0xFFFFF8EC)
                                    : item.swatch,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.08),
                                ),
                              ),
                              child: item.previewAsset != null
                                  ? Padding(
                                      padding: item.slot == RoomSlot.window
                                          ? EdgeInsets.zero
                                          : const EdgeInsets.all(4),
                                      child: Image.asset(
                                        item.previewAsset!,
                                        fit: item.slot == RoomSlot.window
                                            ? BoxFit.cover
                                            : BoxFit.contain,
                                        gaplessPlayback: true,
                                      ),
                                    )
                                  : Icon(
                                      _slot.icon,
                                      color: Colors.white.withValues(
                                        alpha: 0.92,
                                      ),
                                      size: 22,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    item.name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    item.subtitle,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: equipped
                                    ? const Color(0xFF5D9E4E)
                                    : (owned
                                          ? const Color(0xFFDE9537)
                                          : (canAfford
                                                ? const Color(0xFFDE9537)
                                                : AppColors.ruleCellEmpty)),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                              ),
                              onPressed: (equipped && !isMultiSlot)
                                  ? null
                                  : () async {
                                      final ok = await widget.settings
                                          .buyOrEquipRoomItem(item);
                                      if (ok) {
                                        widget.feedback?.placePetSuccess(
                                          streak: 3,
                                          skinId: widget.settings.activeSkin.id,
                                        );
                                      } else if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Недостаточно лапок — пройдите уровень или челлендж ★2!',
                                              ),
                                            ),
                                          );
                                      }
                                    },
                              child: Text(
                                equipped
                                    ? (isMultiSlot ? 'Убрать ✓' : 'Стоит ✓')
                                    : (owned
                                          ? 'Поставить'
                                          : '🐾 ${item.price}'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
