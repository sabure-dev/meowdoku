import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';

class _PostcardItem {
  const _PostcardItem({
    required this.id,
    required this.title,
    required this.caption,
    required this.asset,
    required this.requiredLevels,
  });

  final String id;
  final String title;
  final String caption;
  final String asset;
  final int requiredLevels;
}

/// Collectible seasonal watercolor postcards unlocked by completing levels.
class PostcardsSheet extends StatelessWidget {
  const PostcardsSheet({super.key, required this.settings});

  final AppSettingsController settings;

  static const List<_PostcardItem> _cards = <_PostcardItem>[
    _PostcardItem(
      id: 'spring',
      title: 'Весенняя сакура',
      caption: 'Котик и тёплый чай под лепестками',
      asset: 'assets/icons/postcard_spring.jpg',
      requiredLevels: 15,
    ),
    _PostcardItem(
      id: 'summer',
      title: 'Летний луг',
      caption: 'Сладкий сон в ромашках с бабочками',
      asset: 'assets/icons/postcard_summer.jpg',
      requiredLevels: 45,
    ),
    _PostcardItem(
      id: 'autumn',
      title: 'Осенний фонарик',
      caption: 'Игры в золотых кленовых листьях',
      asset: 'assets/icons/postcard_autumn.jpg',
      requiredLevels: 90,
    ),
    _PostcardItem(
      id: 'winter',
      title: 'Зимнее окошко',
      caption: 'Мягкий шарфик и первый снегопад',
      asset: 'assets/icons/postcard_winter.jpg',
      requiredLevels: 150,
    ),
  ];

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
    final doneCount = settings.completedLevels.length;
    final unlocked = _cards.where((c) => doneCount >= c.requiredLevels).length;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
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
                Text(
                  'Открытки',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  '$unlocked / ${_cards.length}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: theme.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.84,
              ),
              itemCount: _cards.length,
              itemBuilder: (context, i) {
                final card = _cards[i];
                final isOpen = doneCount >= card.requiredLevels;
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
                                      borderRadius: BorderRadius.circular(12),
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
                                                color: const Color(0xFF8C6D5E)
                                                    .withValues(alpha: 0.30),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: const Center(
                                              child: Text(
                                                '?',
                                                style: TextStyle(
                                                  fontSize: 24,
                                                  fontWeight: FontWeight.w900,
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
                                              Text(
                                                '$doneCount / ${card.requiredLevels} ур.',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF6B5044),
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
          ],
        ),
      ),
    );
  }
}
