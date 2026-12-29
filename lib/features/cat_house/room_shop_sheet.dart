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
    this.initialSlot = RoomSlot.window,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;
  final RoomSlot initialSlot;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings, {
    FeedbackService? feedback,
    RoomSlot initialSlot = RoomSlot.window,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RoomShopSheet(
        settings: settings,
        feedback: feedback,
        initialSlot: initialSlot,
      ),
    );
  }

  @override
  State<RoomShopSheet> createState() => _RoomShopSheetState();
}

class _RoomShopSheetState extends State<RoomShopSheet> {
  late RoomSlot _slot = widget.initialSlot;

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
                          item.slot == RoomSlot.garden ||
                          item.slot == RoomSlot.attic ||
                          item.slot == RoomSlot.kitchen ||
                          (item.slot == RoomSlot.plant &&
                              item.id != 'plant_none');
                      final equipped = item.slot == RoomSlot.toy
                          ? widget.settings.isToyEquipped(item.id)
                          : (item.slot == RoomSlot.garden
                                ? widget.settings.isGardenItemEquipped(item.id)
                                : (item.slot == RoomSlot.attic
                                      ? widget.settings.isAtticItemEquipped(
                                          item.id,
                                        )
                                      : (item.slot == RoomSlot.kitchen
                                            ? widget.settings
                                                  .isKitchenItemEquipped(
                                                    item.id,
                                                  )
                                            : (item.slot == RoomSlot.plant
                                                  ? widget.settings
                                                        .isPlantEquipped(
                                                          item.id,
                                                        )
                                                  : item.id == equippedId))));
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
                              child: _buildItemPreview(item),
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

  Widget _buildItemPreview(RoomItem item) {
    if (item.previewAsset != null) {
      return Padding(
        padding: item.slot == RoomSlot.window
            ? EdgeInsets.zero
            : const EdgeInsets.all(4),
        child: Image.asset(
          item.previewAsset!,
          fit: item.slot == RoomSlot.window ? BoxFit.cover : BoxFit.contain,
          gaplessPlayback: true,
        ),
      );
    }
    if (item.id == 'rug_cream' ||
        item.id == 'rug_cloud' ||
        item.id == 'toy_yarn' ||
        item.id == 'toy_butterfly' ||
        item.id == 'toy_mouse' ||
        item.id == 'plant_lights' ||
        item.id == 'garden_lights') {
      return CustomPaint(
        size: const Size(50, 50),
        painter: _ShopItemMiniPainter(item.id),
      );
    }
    return Icon(
      item.slot.icon,
      color: Colors.white.withValues(alpha: 0.92),
      size: 22,
    );
  }
}

/// Crisp miniature painted previews for procedural room items so every single
/// visual item in the shop shows its real look!
class _ShopItemMiniPainter extends CustomPainter {
  const _ShopItemMiniPainter(this.itemId);

  final String itemId;

  static const Color _ink = Color(0xFF5A4035);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = _ink.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    if (itemId == 'rug_cream' || itemId == 'rug_cloud') {
      final oval = Rect.fromCenter(center: c, width: 38, height: 18);
      canvas.drawOval(
        oval,
        Paint()
          ..color = itemId == 'rug_cloud'
              ? const Color(0xFFF6FAFF)
              : const Color(0xFFF3E4D2),
      );
      if (itemId == 'rug_cream') {
        canvas.drawOval(
          oval.deflate(4),
          Paint()
            ..color = const Color(0xFFDDBB94)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
      canvas.drawOval(oval, stroke);
    } else if (itemId == 'toy_yarn') {
      canvas.drawCircle(c, 13, Paint()..color = const Color(0xFFE47B96));
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 10),
        0.3,
        2.1,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 7),
        -1.2,
        2.2,
        false,
        Paint()
          ..color = const Color(0xFFBA4B6E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(c, 13, stroke);
    } else if (itemId == 'toy_butterfly') {
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(-7, -2), width: 14, height: 11),
        Paint()..color = const Color(0xFFB5A4EB),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(7, -2), width: 14, height: 11),
        Paint()..color = const Color(0xFFF6B7C9),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 3.4, height: 12),
        Paint()..color = _ink,
      );
    } else if (itemId == 'toy_mouse') {
      canvas.drawLine(
        c.translate(-9, 1),
        c.translate(-17, -4),
        Paint()
          ..color = const Color(0xFFE89EB2)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      final body = Rect.fromCenter(center: c.translate(2, 1), width: 22, height: 13);
      canvas.drawOval(body, Paint()..color = const Color(0xFFB9AFA9));
      canvas.drawOval(body, stroke);
      canvas.drawCircle(c.translate(7, -5), 3.6, Paint()..color = const Color(0xFFE2C3C7));
      canvas.drawCircle(c.translate(12, 0), 2.0, Paint()..color = const Color(0xFFE87E9C));
    } else if (itemId == 'plant_lights' || itemId == 'garden_lights') {
      final path = Path()
        ..moveTo(5, 16)
        ..quadraticBezierTo(size.width * 0.5, 32, size.width - 5, 16);
      canvas.drawPath(path, stroke);
      for (final x in <double>[13, 25, 37]) {
        final y = x == 25 ? 25.0 : 21.0;
        canvas.drawCircle(
          Offset(x, y),
          7,
          Paint()..color = const Color(0xFFFFD86B).withValues(alpha: 0.45),
        );
        canvas.drawCircle(Offset(x, y), 3.2, Paint()..color = const Color(0xFFFFF4B8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ShopItemMiniPainter old) =>
      old.itemId != itemId;
}
