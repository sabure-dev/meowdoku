import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../game/domain/domain.dart';
import '../settings/app_settings_controller.dart';
import 'star_battle_game_screen.dart';
import 'star_battle_repository.dart';

/// Picker screen for the 200-level **Star Battle (2 питомца)** challenge pack.
class StarBattleLevelsScreen extends StatefulWidget {
  const StarBattleLevelsScreen({
    super.key,
    required this.settings,
    this.feedback,
  });

  final AppSettingsController settings;
  final FeedbackService? feedback;

  @override
  State<StarBattleLevelsScreen> createState() => _StarBattleLevelsScreenState();
}

class _StarBattleLevelsScreenState extends State<StarBattleLevelsScreen> {
  final _repo = const StarBattleRepository();
  List<StarBattlePuzzle> _puzzles = const <StarBattlePuzzle>[];
  bool _loading = true;
  int _sizeFilter = 0; // 0 = all, 8, 9, 10

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await _repo.loadPack();
    if (!mounted) return;
    setState(() {
      _puzzles = loaded;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final filtered = _sizeFilter == 0
        ? _puzzles
        : _puzzles.where((p) => p.size == _sizeFilter).toList(growable: false);

    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final completed = widget.settings.starBattleCompleted;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.iconPrimary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: <Widget>[
                                Text(
                                  'Испытания ★2',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  'По 2 питомца на цвет, строку и столбец • ${completed.length}/${_puzzles.length}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 42),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          for (final item in const <(int, String)>[
                            (0, 'Все'),
                            (8, '8×8'),
                            (9, '9×9'),
                            (10, '10×10'),
                          ]) ...<Widget>[
                            if (item.$1 != 0) const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(
                                item.$2,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _sizeFilter == item.$1
                                      ? Colors.white
                                      : theme.textPrimary,
                                ),
                              ),
                              selected: _sizeFilter == item.$1,
                              selectedColor: const Color(0xFF7959AE),
                              backgroundColor: theme.surface,
                              showCheckmark: false,
                              side: BorderSide.none,
                              onSelected: (_) =>
                                  setState(() => _sizeFilter = item.$1),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 0.9,
                                  ),
                              itemCount: filtered.length,
                              itemBuilder: (context, i) {
                                final p = filtered[i];
                                final done = completed.contains(p.id);
                                final accent = p.size == 8
                                    ? const Color(0xFF4FA29A)
                                    : (p.size == 9
                                          ? const Color(0xFF7959AE)
                                          : const Color(0xFFBA65A6));
                                return Container(
                                  decoration: BoxDecoration(
                                    color: done
                                        ? const Color(0xFFE7F2E2)
                                        : theme.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: AppTheme.subtleShadow,
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        final realIdx = _puzzles.indexWhere(
                                          (x) => x.id == p.id,
                                        );
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => StarBattleGameScreen(
                                              puzzles: _puzzles,
                                              initialIndex: realIdx < 0
                                                  ? 0
                                                  : realIdx,
                                              settings: widget.settings,
                                              feedback: widget.feedback,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Stack(
                                        children: <Widget>[
                                          Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: <Widget>[
                                                Text(
                                                  '★${p.id}',
                                                  style: TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w800,
                                                    color: theme.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  '${p.size}×${p.size}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: accent,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (done)
                                            const Positioned(
                                              right: 6,
                                              top: 6,
                                              child: Icon(
                                                Icons.check_circle_rounded,
                                                size: 16,
                                                color: Color(0xFF5D9E4E),
                                              ),
                                            ),
                                        ],
                                      ),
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
          ),
        );
      },
    );
  }
}
