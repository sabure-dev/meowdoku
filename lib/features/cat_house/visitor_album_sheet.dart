import 'package:material_ui/material_ui.dart';

import '../settings/app_settings_controller.dart';
import 'rare_visitors_catalog.dart';

/// Two-tab cozy sheet: **Альбом гостей** (7 rare traveler cats with lure hints
/// and souvenirs) + **Дневник домика** (45+ varied daily mini-stories!).
class VisitorAlbumSheet extends StatefulWidget {
  const VisitorAlbumSheet({
    super.key,
    required this.settings,
    required this.diaryEntries,
    required this.onGenerateStory,
  });

  final AppSettingsController settings;
  final List<String> diaryEntries;
  final String Function() onGenerateStory;

  static Future<void> show(
    BuildContext context, {
    required AppSettingsController settings,
    required List<String> diaryEntries,
    required String Function() onGenerateStory,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: settings.activeTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VisitorAlbumSheet(
        settings: settings,
        diaryEntries: diaryEntries,
        onGenerateStory: onGenerateStory,
      ),
    );
  }

  @override
  State<VisitorAlbumSheet> createState() => _VisitorAlbumSheetState();
}

class _VisitorAlbumSheetState extends State<VisitorAlbumSheet> {
  int _tab = 0;
  late final List<String> _entries = List<String>.of(widget.diaryEntries);

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final met = widget.settings.discoveredVisitors;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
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
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: <ButtonSegment<int>>[
                  ButtonSegment<int>(
                    value: 0,
                    icon: const Icon(Icons.auto_stories_rounded, size: 17),
                    label: Text(
                      'Встречи (${met.length}/${RareVisitorsCatalog.all.length})',
                    ),
                  ),
                  const ButtonSegment<int>(
                    value: 1,
                    icon: Icon(Icons.edit_note_rounded, size: 18),
                    label: Text('Дневник'),
                  ),
                ],
                selected: <int>{_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _tab == 0
                    ? GridView.builder(
                        shrinkWrap: true,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.80,
                        ),
                        itemCount: RareVisitorsCatalog.all.length,
                        itemBuilder: (_, i) {
                          final v = RareVisitorsCatalog.all[i];
                          final count = met[v.id] ?? 0;
                          final found = count > 0;
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: found
                                  ? Colors.white
                                  : theme.surfaceSoft,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: found
                                    ? v.accent.withValues(alpha: 0.55)
                                    : Colors.transparent,
                                width: 1.8,
                              ),
                            ),
                            child: Column(
                              children: <Widget>[
                                Expanded(
                                  child: ColorFiltered(
                                    colorFilter: found
                                        ? const ColorFilter.mode(
                                            Colors.transparent,
                                            BlendMode.dst,
                                          )
                                        : const ColorFilter.mode(
                                            Color(0xFF9C8E84),
                                            BlendMode.srcIn,
                                          ),
                                    child: Opacity(
                                      opacity: found ? 1.0 : 0.30,
                                      child: Image.asset(
                                        v.asset,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  found ? v.name : '???',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  found
                                      ? 'Сувенир: ${v.souvenir} (×$count)'
                                      : v.lureHint,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: found
                                        ? v.accent
                                        : theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : Column(
                        children: <Widget>[
                          Flexible(
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: _entries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) => Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.surfaceSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _entries[i],
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFDE9537),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                final line = widget.onGenerateStory();
                                setState(() => _entries.insert(0, line));
                              },
                              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                              label: const Text('Подсмотреть за котиками'),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
