import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';

class _PostcardItem {
  const _PostcardItem({
    required this.id,
    required this.title,
    required this.caption,
    required this.asset,
    required this.progressText,
    required this.isUnlocked,
  });

  final String id;
  final String title;
  final String caption;
  final String asset;
  final String Function(AppSettingsController s) progressText;
  final bool Function(AppSettingsController s) isUnlocked;
}

/// Collectible seasonal & achievement watercolor postcards (8 total!).
/// Locked postcards stay completely hidden behind a mystery sealed card!
class PostcardsSheet extends StatelessWidget {
  const PostcardsSheet({super.key, required this.settings});

  final AppSettingsController settings;

  static final List<_PostcardItem> _cards = <_PostcardItem>[
    _PostcardItem(
      id: 'spring',
      title: 'Весенняя сакура',
      caption: 'Котик и тёплый чай под лепестками',
      asset: 'assets/icons/postcard_spring.jpg',
      progressText: (s) => '${s.completedLevels.length} / 15 ур.',
      isUnlocked: (s) => s.completedLevels.length >= 15,
    ),
    _PostcardItem(
      id: 'summer',
      title: 'Летний луг',
      caption: 'Сладкий сон в ромашках с бабочками',
      asset: 'assets/icons/postcard_summer.jpg',
      progressText: (s) => '${s.completedLevels.length} / 45 ур.',
      isUnlocked: (s) => s.completedLevels.length >= 45,
    ),
    _PostcardItem(
      id: 'autumn',
      title: 'Осенний фонарик',
      caption: 'Игры в золотых кленовых листьях',
      asset: 'assets/icons/postcard_autumn.jpg',
      progressText: (s) => '${s.completedLevels.length} / 90 ур.',
      isUnlocked: (s) => s.completedLevels.length >= 90,
    ),
    _PostcardItem(
      id: 'winter',
      title: 'Зимнее окошко',
      caption: 'Мягкий шарфик и первый снегопад',
      asset: 'assets/icons/postcard_winter.jpg',
      progressText: (s) => '${s.completedLevels.length} / 150 ур.',
      isUnlocked: (s) => s.completedLevels.length >= 150,
    ),
    _PostcardItem(
      id: 'attic',
      title: 'Звёздный чердак',
      caption: 'Созвездия над мягкой подушкой',
      asset: 'assets/icons/postcard_attic.jpg',
      progressText: (s) => 'Чисто: ${s.flawlessWins} / 10',
      isUnlocked: (s) => s.flawlessWins >= 10,
    ),
    _PostcardItem(
      id: 'tea',
      title: 'Утренний чай',
      caption: 'Свежий круассан и лучи солнца на кухне',
      asset: 'assets/icons/postcard_tea.jpg',
      progressText: (s) => 'Серия: ${s.bestStreak} / 7 дн.',
      isUnlocked: (s) => s.bestStreak >= 7,
    ),
    _PostcardItem(
      id: 'garden',
      title: 'Секретный сад',
      caption: 'Тихий вечер под цветущим кото-деревом',
      asset: 'assets/icons/postcard_garden.jpg',
      progressText: (s) => '${s.completedLevels.length} / 200 ур.',
      isUnlocked: (s) => s.completedLevels.length >= 200,
    ),
    _PostcardItem(
      id: 'friends',
      title: 'Клуб друзей',
      caption: 'Все четверо котиков вместе на пледе',
      asset: 'assets/icons/postcard_friends.jpg',
      progressText: (s) => 'Гостей: ${s.discoveredVisitors.length} / 7',
      isUnlocked: (s) => s.discoveredVisitors.length >= 7,
    ),
  ];

  /// Returns asset paths of all currently unlocked postcards (used by Attic pinboard!).
  static List<String> unlockedAssets(AppSettingsController settings) =>
      _cards
          .where((c) => c.isUnlocked(settings))
          .map((c) => c.asset)
          .toList(growable: false);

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
      builder: (_) => PostcardsSheet(settings: settings),
    );
  }

  void _openViewer(BuildContext context, _PostcardItem card) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(card.asset, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              Text(
                card.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4E362C),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                card.caption,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF7D6357),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(),
                child: const Text('Закрыть'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = settings.activeTheme;
    final unlocked = _cards.where((c) => c.isUnlocked(settings)).length;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.textSecondary.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Text(
                    'Открытки',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: theme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$unlocked / ${_cards.length}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: theme.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.84,
                  ),
                  itemCount: _cards.length,
                  itemBuilder: (context, i) {
                    final card = _cards[i];
                    final isOpen = card.isUnlocked(settings);
                    return GestureDetector(
                      onTap: isOpen ? () => _openViewer(context, card) : null,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isOpen ? Colors.white : theme.surfaceSoft,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: isOpen
                              ? <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.07),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          children: <Widget>[
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: isOpen
                                    ? Image.asset(
                                        card.asset,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        height: double.infinity,
                                      )
                                    : Container(
                                        width: double.infinity,
                                        height: double.infinity,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: <Color>[
                                              Color(0xFFEBE1D6),
                                              Color(0xFFDCCFC2),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFC8B7A6),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Container(
                                                width: 48,
                                                height: 48,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF8C6D5E)
                                                      .withValues(alpha: 0.16),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFF8C6D5E,
                                                    ).withValues(alpha: 0.30),
                                                    width: 1.5,
                                                  ),
                                                ),
                                                child: const Center(
                                                  child: Text(
                                                    '?',
                                                    style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: Color(0xFF6B5044),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  const Icon(
                                                    Icons.lock_rounded,
                                                    size: 13,
                                                    color: Color(0xFF7D6357),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Flexible(
                                                    child: Text(
                                                      card.progressText(
                                                        settings,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: Color(
                                                          0xFF6B5044,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isOpen ? card.title : 'Секретная открытка',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isOpen
                                    ? const Color(0xFF4E362C)
                                    : theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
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
