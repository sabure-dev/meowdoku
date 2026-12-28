import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../game/domain/domain.dart';
import '../settings/app_settings_controller.dart';

enum _LevelFilter { all, inProgress, unfinished, s5, s6, s7, s8, s9, s10 }

extension on _LevelFilter {
  String get label => switch (this) {
    _LevelFilter.all => 'Все',
    _LevelFilter.inProgress => 'В процессе',
    _LevelFilter.unfinished => 'Непройденные',
    _LevelFilter.s5 => '5×5',
    _LevelFilter.s6 => '6×6',
    _LevelFilter.s7 => '7×7',
    _LevelFilter.s8 => '8×8',
    _LevelFilter.s9 => '9×9',
    _LevelFilter.s10 => '10×10',
  };

  int? get sizeFilter => switch (this) {
    _LevelFilter.s5 => 5,
    _LevelFilter.s6 => 6,
    _LevelFilter.s7 => 7,
    _LevelFilter.s8 => 8,
    _LevelFilter.s9 => 9,
    _LevelFilter.s10 => 10,
    _ => null,
  };
}

/// Campaign level picker grid with status/size filters and quick jump.
class LevelsScreen extends StatefulWidget {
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
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  _LevelFilter _filter = _LevelFilter.all;

  List<int> _filteredIndices() {
    final out = <int>[];
    final sizeTarget = _filter.sizeFilter;
    for (var i = 0; i < widget.levels.length; i++) {
      final p = widget.levels[i];
      final done = widget.settings.isLevelCompleted(p.id);
      final inProgress = !done && widget.settings.hasSavedSession(p.id);
      final match = switch (_filter) {
        _LevelFilter.all => true,
        _LevelFilter.inProgress => inProgress,
        _LevelFilter.unfinished => !done,
        _ => sizeTarget != null && p.size == sizeTarget,
      };
      if (match) out.add(i);
    }
    return out;
  }

  Future<void> _openQuickJump() async {
    final ctrl = TextEditingController();
    final maxId = widget.levels.isEmpty ? 1 : widget.levels.last.id;
    final picked = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: widget.settings.activeTheme.surface,
        title: const Text('Перейти к уровню'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'Номер от 1 до $maxId',
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (raw) {
            final n = int.tryParse(raw.trim());
            if (n != null) Navigator.of(dialogCtx).pop(n);
          },
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text.trim());
              if (n != null) Navigator.of(dialogCtx).pop(n);
            },
            child: const Text('Открыть'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (picked == null || !mounted) return;
    final idx = widget.levels.indexWhere((p) => p.id == picked);
    if (idx >= 0) {
      widget.onSelectLevel(idx);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Уровень $picked не найден (1–$maxId).')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = widget.settings.activeTheme;
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final indices = _filteredIndices();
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
                          _CircleHeaderBtn(
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          Expanded(
                            child: Column(
                              children: <Widget>[
                                Text(
                                  'Уровни',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: cs.onSurface,
                                  ),
                                ),
                                Text(
                                  'Показано: ${indices.length} из ${widget.levels.length}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _CircleHeaderBtn(
                            icon: Icons.tag_rounded,
                            tooltip: 'Перейти по номеру',
                            onTap: _openQuickJump,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _LevelFilter.values.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final f = _LevelFilter.values[i];
                          final selected = f == _filter;
                          return ChoiceChip(
                            label: Text(
                              f.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : cs.onSurface,
                              ),
                            ),
                            selected: selected,
                            selectedColor: theme.accent,
                            backgroundColor: cs.surface,
                            showCheckmark: false,
                            side: BorderSide.none,
                            onSelected: (_) => setState(() => _filter = f),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: indices.isEmpty
                          ? const Center(
                              child: Text(
                                'Нет уровней по этому фильтру',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 0.92,
                                  ),
                              itemCount: indices.length,
                              itemBuilder: (context, i) {
                                final realIdx = indices[i];
                                final puzzle = widget.levels[realIdx];
                                final done =
                                    widget.settings.isLevelCompleted(puzzle.id);
                                final isCurrent =
                                    widget.settings.lastLevelId == puzzle.id;
                                final inProgress = !done &&
                                    widget.settings.hasSavedSession(puzzle.id);

                                return _LevelTile(
                                  puzzle: puzzle,
                                  done: done,
                                  cleanNoHint: widget.settings.isCleanNoHint(
                                    puzzle.id,
                                  ),
                                  isCurrent: isCurrent,
                                  inProgress: inProgress,
                                  onTap: () => widget.onSelectLevel(realIdx),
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

class _CircleHeaderBtn extends StatelessWidget {
  const _CircleHeaderBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: cs.surface,
        shape: BoxShape.circle,
        boxShadow: AppTheme.softShadow,
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: cs.onSurface),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.puzzle,
    required this.done,
    this.cleanNoHint = false,
    required this.isCurrent,
    required this.inProgress,
    required this.onTap,
  });

  final Puzzle puzzle;
  final bool done;
  final bool cleanNoHint;
  final bool isCurrent;
  final bool inProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = done
        ? (isDark ? const Color(0xFF2F4432) : const Color(0xFFE7F2E2))
        : (isCurrent
              ? (isDark ? const Color(0xFF473728) : const Color(0xFFFFF2DF))
              : cs.surface);
    final accent = AppColors.regionColor(puzzle.size - 5);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
        border: isCurrent
            ? Border.all(color: cs.primary, width: 2)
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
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
                Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(
                    cleanNoHint
                        ? Icons.workspace_premium_rounded
                        : Icons.check_circle_rounded,
                    size: cleanNoHint ? 17 : 16,
                    color: cleanNoHint
                        ? const Color(0xFFDE9537)
                        : const Color(0xFF5D9E4E),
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
