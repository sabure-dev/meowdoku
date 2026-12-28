import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/pets/pet_skin.dart';
import '../../levels/level_repository.dart';
import '../domain/domain.dart';
import 'widgets/game_top_bar.dart';
import 'widgets/lives_pill.dart';
import 'widgets/puzzle_board.dart';
import 'widgets/rules_banner.dart';

/// Main game screen rendering the cozy Meowdoku board layout.
///
/// In M2 this screen showcases the visual design with a live level preview
/// switcher (5x5..9x9); full tap/double-tap/swipe gameplay lands in M3.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.initialPuzzle,
    this.repository = const LevelRepository(),
    this.skin = PetSkins.cat,
  });

  final Puzzle? initialPuzzle;
  final LevelRepository repository;
  final PetSkin skin;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  List<Puzzle> _levels = const <Puzzle>[];
  int _index = 0;
  bool _showSampleMark = true;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialPuzzle != null) {
      _levels = <Puzzle>[widget.initialPuzzle!];
      _loading = false;
    } else {
      _loadLevels();
    }
  }

  Future<void> _loadLevels() async {
    try {
      final loaded = await widget.repository.loadCampaign();
      if (!mounted) return;
      // Default to level 41 (first 9x9) so M2 preview mirrors the reference.
      final defaultIndex = loaded.indexWhere((p) => p.size == 9);
      setState(() {
        _levels = loaded;
        _index = defaultIndex >= 0 ? defaultIndex : 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить уровни: $e';
        _loading = false;
      });
    }
  }

  void _stepLevel(int delta) {
    if (_levels.isEmpty) return;
    setState(() {
      _index = (_index + delta + _levels.length) % _levels.length;
    });
  }

  void _jumpToSize(int size) {
    final target = _levels.indexWhere((p) => p.size == size);
    if (target >= 0) {
      setState(() => _index = target);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.iconPrimary),
        ),
      );
    }
    if (_error != null || _levels.isEmpty) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error ?? 'Нет доступных уровней',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final puzzle = _levels[_index];
    final previewPets = _showSampleMark
        ? <CellCoord>{puzzle.solutionCoords.first}
        : <CellCoord>{};
    final previewCrosses = _showSampleMark
        ? PuzzleRules.autoCrossCells(puzzle, puzzle.solutionCoords.first)
        : <CellCoord>{};

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      GameTopBar(
                        level: puzzle.id,
                        score: 575,
                        onBack: () => _stepLevel(-1),
                        onSettings: () {
                          setState(() => _showSampleMark = !_showSampleMark);
                        },
                      ),
                      const SizedBox(height: 14),
                      LivesPill(lives: 3, skin: widget.skin),
                      const SizedBox(height: 12),
                      RulesBanner(skin: widget.skin),
                      const SizedBox(height: 20),
                      PuzzleBoard(
                        puzzle: puzzle,
                        pets: previewPets,
                        crosses: previewCrosses,
                        skin: widget.skin,
                      ),
                      const SizedBox(height: 20),
                      _PreviewToolbar(
                        currentSize: puzzle.size,
                        showSample: _showSampleMark,
                        onPrev: () => _stepLevel(-1),
                        onNext: () => _stepLevel(1),
                        onJump5: () => _jumpToSize(5),
                        onJump9: () => _jumpToSize(9),
                        onToggleSample: () {
                          setState(() => _showSampleMark = !_showSampleMark);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Temporary M2 preview controls to inspect 5x5 / 9x9 layout quickly.
/// Replaced with real Undo / Clear / Hint controls in M3.
class _PreviewToolbar extends StatelessWidget {
  const _PreviewToolbar({
    required this.currentSize,
    required this.showSample,
    required this.onPrev,
    required this.onNext,
    required this.onJump5,
    required this.onJump9,
    required this.onToggleSample,
  });

  final int currentSize;
  final bool showSample;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onJump5;
  final VoidCallback onJump9;
  final VoidCallback onToggleSample;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: <Widget>[
          IconButton(
            onPressed: onPrev,
            tooltip: 'Предыдущий уровень',
            icon: const Icon(Icons.chevron_left_rounded),
            color: AppColors.iconPrimary,
            visualDensity: VisualDensity.compact,
          ),
          _ChipButton(
            label: '5×5',
            selected: currentSize == 5,
            onTap: onJump5,
          ),
          _ChipButton(
            label: '9×9',
            selected: currentSize == 9,
            onTap: onJump9,
          ),
          _ChipButton(
            label: showSample ? 'Пример: вкл' : 'Пример: выкл',
            selected: showSample,
            onTap: onToggleSample,
          ),
          IconButton(
            onPressed: onNext,
            tooltip: 'Следующий уровень',
            icon: const Icon(Icons.chevron_right_rounded),
            color: AppColors.iconPrimary,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEADCD2) : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
