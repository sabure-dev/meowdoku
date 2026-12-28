import 'package:material_ui/material_ui.dart';

import '../../core/pets/pet_media_widgets.dart';
import '../../core/pets/pet_skin.dart';
import '../settings/app_settings_controller.dart';
import 'cat_house_catalog.dart';
import 'cat_house_snapshot.dart';
import 'cat_house_social_service.dart';

/// Bottom sheet for customizing **individual names & outfits** for each of the
/// 4 cats inside the **Кото-дом**.
class CatRosterSheet extends StatefulWidget {
  const CatRosterSheet({super.key, required this.settings});

  final AppSettingsController settings;

  static Future<void> show(
    BuildContext context,
    AppSettingsController settings,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CatRosterSheet(settings: settings),
    );
  }

  @override
  State<CatRosterSheet> createState() => _CatRosterSheetState();
}

class _CatRosterSheetState extends State<CatRosterSheet> {
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  final Map<String, String> _selectedAcc = <String, String>{};

  @override
  void initState() {
    super.initState();
    for (final skin in PetSkins.handDrawnCats) {
      _controllers[skin.id] = TextEditingController(
        text: widget.settings.catNameFor(skin),
      );
      _selectedAcc[skin.id] = widget.settings.catAccessoryFor(skin.id);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveAll() async {
    for (final skin in PetSkins.handDrawnCats) {
      await widget.settings.setCatProfile(
        skinId: skin.id,
        name: _controllers[skin.id]!.text,
        accessoryId: _selectedAcc[skin.id] ?? 'acc_none',
      );
    }
    await CatHouseSocialService.publishMyRoom(
      CatHouseSnapshot.fromSettings(widget.settings),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final accItems = CatHouseCatalog.forSlot(RoomSlot.accessory);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                child: Row(
                  children: <Widget>[
                    Text(
                      'Питомцы и наряды',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Свои имена',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  itemCount: PetSkins.handDrawnCats.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final skin = PetSkins.handDrawnCats[i];
                    final chosenAcc = _selectedAcc[skin.id] ?? 'acc_none';
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.surfaceSoft,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              PetHeadWidget(skin: skin, size: 42),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _controllers[skin.id],
                                  decoration: InputDecoration(
                                    isDense: true,
                                    labelText: 'Кличка (${skin.displayName})',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: <Widget>[
                              for (final item in accItems)
                                if (widget.settings.ownsRoomItem(item.id))
                                  ChoiceChip(
                                    avatar: item.previewAsset != null
                                        ? Image.asset(
                                            item.previewAsset!,
                                            width: 18,
                                            height: 18,
                                          )
                                        : const Icon(
                                            Icons.block_rounded,
                                            size: 15,
                                          ),
                                    label: Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    selected: chosenAcc == item.id,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(
                                      () => _selectedAcc[skin.id] = item.id,
                                    ),
                                  ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDE9537),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _saveAll,
                    child: const Text(
                      'Сохранить наряды',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
