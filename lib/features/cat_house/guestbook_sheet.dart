import 'package:material_ui/material_ui.dart';

import '../../core/pets/pet_media_widgets.dart';
import '../../core/pets/pet_skin.dart';
import '../settings/app_settings_controller.dart';
import 'cat_house_social_service.dart';

/// Cozy **Гостевая книга** showing friends who recently visited your Cat House.
class GuestbookSheet extends StatefulWidget {
  const GuestbookSheet({super.key, required this.settings});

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
      builder: (_) => GuestbookSheet(settings: settings),
    );
  }

  @override
  State<GuestbookSheet> createState() => _GuestbookSheetState();
}

class _GuestbookSheetState extends State<GuestbookSheet> {
  late final Future<List<RoomVisitEntry>> _future =
      CatHouseSocialService.fetchMyGuestbook();

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 2) return 'только что';
    if (diff.inMinutes < 60) return '${diff.inMinutes} мин назад';
    if (diff.inHours < 24) return '${diff.inHours} ч назад';
    return '${diff.inDays} дн назад';
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.65,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.menu_book_rounded,
                    color: Color(0xFFB36E18),
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Гостевая книга',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: FutureBuilder<List<RoomVisitEntry>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      );
                    }
                    final entries = snap.data ?? const <RoomVisitEntry>[];
                    if (entries.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Пока никто не заходил в гости. Позовите друзей из вкладки «Онлайн»!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textSecondary,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final e = entries[i];
                        final skin = PetSkins.byId(e.visitorSkinId);
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.surfaceSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: <Widget>[
                              PetHeadWidget(skin: skin, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      e.visitorName,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      e.message,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                _relativeTime(e.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
