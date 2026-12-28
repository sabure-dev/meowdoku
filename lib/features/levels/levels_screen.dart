import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../game/domain/domain.dart';
import '../settings/app_settings_controller.dart';

/// Campaign level picker grid showing board size, difficulty, and completion.
class LevelsScreen extends StatelessWidget {
  const LevelsScreen({
    super.key,
    required this.levels,
    required this.settings,
    required this.onSelectLevel,
  });

  final List<Puzzle> levels;
  final AppSettingsController settings;
  final void Function(int index) onSelectLevel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
                          const Expanded(
                            child: Text(
                              'Уровни',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 42),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.92,
                            ),
                        itemCount: levels.length,
                        itemBuilder: (context, index) {
                          final puzzle = levels[index];
                          final done = settings.isLevelCompleted(puzzle.id);
                          final isCurrent = settings.lastLevelId == puzzle.id;
                          final inProgress =
                              !done && settings.hasSavedSession(puzzle.id);

                          return _LevelTile(
                            puzzle: puzzle,
                            done: done,
                            isCurrent: isCurrent,
                            inProgress: inProgress,
                            onTap: () => onSelectLevel(index),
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

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.puzzle,
    required this.done,
    required this.isCurrent,
    required this.inProgress,
    required this.onTap,
  });

  final Puzzle puzzle;
  final bool done;
  final bool isCurrent;
  final bool inProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = done
        ? const Color(0xFFE7F2E2)
        : (isCurrent ? const Color(0xFFFFF2DF) : AppColors.surface);
    final accent = AppColors.regionColor(puzzle.size - 5);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
        border: isCurrent
            ? Border.all(color: const Color(0xFFDE9537), width: 2)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${puzzle.id}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${puzzle.size}×${puzzle.size}',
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
                )
              else if (inProgress)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDE9537),
                      shape: BoxShape.circle,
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
