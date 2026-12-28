import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/feedback/feedback_service.dart';
import '../../core/pets/animated_pet_head.dart';
import '../game/domain/domain.dart';
import '../game/presentation/widgets/confetti_overlay.dart';
import '../game/presentation/widgets/cross_painter.dart';
import '../game/presentation/widgets/game_result_dialog.dart';
import '../game/presentation/widgets/game_toolbar.dart';
import '../game/presentation/widgets/game_top_bar.dart';
import '../game/presentation/widgets/hint_card.dart';
import '../game/presentation/widgets/lives_pill.dart';
import '../settings/app_settings_controller.dart';
import '../settings/settings_sheet.dart';

/// Full playable **2-Star Battle** challenge screen:
/// **EXACTLY 2 pets per color, row, and column**, no touching!
class StarBattleGameScreen extends StatefulWidget {
  const StarBattleGameScreen({
    super.key,
    required this.puzzles,
    required this.initialIndex,
    required this.settings,
    this.feedback,
  });

  final List<StarBattlePuzzle> puzzles;
  final int initialIndex;
  final AppSettingsController settings;
  final FeedbackService? feedback;

  @override
  State<StarBattleGameScreen> createState() => _StarBattleGameScreenState();
}

class _StarBattleGameScreenState extends State<StarBattleGameScreen> {
  late int _index;
  late StarBattlePuzzle _puzzle;

  Set<CellCoord> _pets = <CellCoord>{};
  Set<CellCoord> _manualCrosses = <CellCoord>{};
  Set<CellCoord> _wrongCrosses = <CellCoord>{};
  Set<CellCoord> _notes = <CellCoord>{};
  bool _noteMode = false;
  int _lives = 3;
  int _mistakes = 0;
  int _score = 0;
  int _streak = 0;
  CellCoord? _errorCell;
  Timer? _errorTimer;
  bool _showConfetti = false;
  bool _won = false;
  bool _lost = false;

  // Logical hint state.
  HintSuggestion? _activeHint;

  // Undo/Redo snapshots.
  final List<(Set<CellCoord>, Set<CellCoord>, Set<CellCoord>, int, int)>
  _undoStack = <(Set<CellCoord>, Set<CellCoord>, Set<CellCoord>, int, int)>[];
  final List<(Set<CellCoord>, Set<CellCoord>, Set<CellCoord>, int, int)>
  _redoStack = <(Set<CellCoord>, Set<CellCoord>, Set<CellCoord>, int, int)>[];

  // Swipe painting.
  bool _swipePaintCross = true;
  bool _swipeActive = false;

  final Stopwatch _sw = Stopwatch();

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.puzzles.length - 1);
    _loadCurrent();
  }

  @override
  void dispose() {
    _errorTimer?.cancel();
    _sw.stop();
    super.dispose();
  }

  void _loadCurrent() {
    _puzzle = widget.puzzles[_index];
    _pets = <CellCoord>{};
    _manualCrosses = <CellCoord>{};
    _wrongCrosses = <CellCoord>{};
    _notes = <CellCoord>{};
    _undoStack.clear();
    _redoStack.clear();
    _lives = 3;
    _mistakes = 0;
    _score = 0;
    _streak = 0;
    _errorCell = null;
    _showConfetti = false;
    _won = false;
    _lost = false;
    _clearHint();
    _sw
      ..reset()
      ..start();
  }

  void _pushUndo() {
    _undoStack.add((
      Set<CellCoord>.from(_pets),
      Set<CellCoord>.from(_manualCrosses),
      Set<CellCoord>.from(_notes),
      _score,
      _streak,
    ));
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.isEmpty || _won || _lost) return;
    _redoStack.add((
      Set<CellCoord>.from(_pets),
      Set<CellCoord>.from(_manualCrosses),
      Set<CellCoord>.from(_notes),
      _score,
      _streak,
    ));
    final prev = _undoStack.removeLast();
    setState(() {
      _pets = prev.$1;
      _manualCrosses = prev.$2;
      _notes = prev.$3;
      _score = prev.$4;
      _streak = prev.$5;
      _clearHint();
    });
  }

  void _redo() {
    if (_redoStack.isEmpty || _won || _lost) return;
    _undoStack.add((
      Set<CellCoord>.from(_pets),
      Set<CellCoord>.from(_manualCrosses),
      Set<CellCoord>.from(_notes),
      _score,
      _streak,
    ));
    final next = _redoStack.removeLast();
    setState(() {
      _pets = next.$1;
      _manualCrosses = next.$2;
      _notes = next.$3;
      _score = next.$4;
      _streak = next.$5;
      _clearHint();
    });
  }

  Set<CellCoord> get _autoCrosses => widget.settings.autoCrossEnabled
      ? StarBattleRules.autoCrossCells(_puzzle, _pets)
      : const <CellCoord>{};

  void _clearHint() {
    _activeHint = null;
  }

  void _onTapCell(CellCoord coord) {
    if (_won || _lost || _pets.contains(coord)) return;
    if (_autoCrosses.contains(coord) &&
        !_manualCrosses.contains(coord) &&
        !_wrongCrosses.contains(coord)) {
      return;
    }
    _pushUndo();
    setState(() {
      if (_noteMode &&
          !_manualCrosses.contains(coord) &&
          !_wrongCrosses.contains(coord)) {
        if (!_notes.remove(coord)) _notes.add(coord);
      } else if (_wrongCrosses.remove(coord)) {
        _manualCrosses.remove(coord);
      } else if (!_manualCrosses.remove(coord)) {
        _manualCrosses.add(coord);
        _notes.remove(coord);
      }
      if (_activeHint?.target == coord) _clearHint();
    });
    widget.feedback?.tapCross();
  }

  void _onDoubleTapCell(CellCoord coord) {
    if (_won || _lost) return;
    if (_pets.contains(coord)) {
      _pushUndo();
      setState(() {
        _pets.remove(coord);
        _clearHint();
      });
      return;
    }
    if (!_puzzle.isSolutionCell(coord.row, coord.col)) {
      _mistakes++;
      _streak = 0;
      if (!widget.settings.softMode) {
        _lives = (_lives - 1).clamp(0, 3);
      }
      _errorTimer?.cancel();
      setState(() {
        _wrongCrosses.add(coord);
        _manualCrosses.remove(coord);
        _notes.remove(coord);
        _errorCell = coord;
        if (!widget.settings.softMode && _lives == 0) _lost = true;
      });
      widget.feedback?.mistakeError();
      _errorTimer = Timer(const Duration(milliseconds: 550), () {
        if (mounted) setState(() => _errorCell = null);
      });
      if (_lost) _showDefeat();
      return;
    }

    _pushUndo();
    setState(() {
      _pets.add(coord);
      _manualCrosses.remove(coord);
      _wrongCrosses.remove(coord);
      _notes.remove(coord);
      _streak++;
      _score += 12 + (_streak - 1) * 2;
      _clearHint();
    });

    if (StarBattleRules.isSolved(_puzzle, _pets)) {
      _sw.stop();
      setState(() {
        _won = true;
        _showConfetti = true;
        _score += _mistakes == 0 ? 100 : 40;
      });
      widget.feedback?.levelWon();
      widget.settings.recordStarBattleCompleted(
        puzzleId: _puzzle.id,
        earnedScore: _score,
        mistakes: _mistakes,
      );
      _showVictory();
    } else {
      widget.feedback?.placePetSuccess(
        streak: _streak,
        skinId: widget.settings.activeSkin.id,
      );
    }
  }

  void _requestHint() {
    if (_won || _lost) return;
    widget.feedback?.hintRequested();
    final h = StarBattleHintEngine.nextHint(
      puzzle: _puzzle,
      placedPets: _pets,
      crossedCells: <CellCoord>{..._manualCrosses, ..._wrongCrosses},
    );
    if (h == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Сложный момент — попробуйте поставить крестик в одной из узких зон и проверьте снова.',
            ),
          ),
        );
      return;
    }
    setState(() {
      _activeHint = HintSuggestion(
        target: h.target,
        kind: h.isWrongCross
            ? HintKind.wrongCross
            : (h.isPlacePet ? HintKind.placePet : HintKind.eliminateCross),
        messageRu: h.messageRu,
        highlightCells: h.evidence,
      );
    });
  }

  Future<void> _showVictory() async {
    final bonusPaws = _mistakes == 0 ? 75 : 55;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => VictoryDialog(
        level: _puzzle.id,
        score: _score,
        mistakes: _mistakes,
        skin: widget.settings.activeSkin,
        rewardLabel: '+$bonusPaws 🐾 лапок',
        onNextLevel: () {
          Navigator.of(dialogCtx).pop();
          setState(() {
            _index = (_index + 1) % widget.puzzles.length;
            _loadCurrent();
          });
        },
        onReplay: () {
          Navigator.of(dialogCtx).pop();
          setState(_loadCurrent);
        },
      ),
    );
  }

  Future<void> _showDefeat() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => DefeatDialog(
        skin: widget.settings.activeSkin,
        onContinue: () {
          Navigator.of(dialogCtx).pop();
          setState(() {
            _lives = 3;
            _lost = false;
          });
        },
        onRestart: () {
          Navigator.of(dialogCtx).pop();
          setState(_loadCurrent);
        },
      ),
    );
  }

  CellCoord? _coordFromOffset(Offset local, double boardPx) {
    final cellPx = boardPx / _puzzle.size;
    final c = (local.dx / cellPx).floor();
    final r = (local.dy / cellPx).floor();
    if (!_puzzle.isInBounds(r, c)) return null;
    return CellCoord(r, c);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final skin = widget.settings.activeSkin;
    final autoCrosses = _autoCrosses;
    final allCrosses = <CellCoord>{
      ...autoCrosses,
      ..._manualCrosses,
      ..._wrongCrosses,
    };

    return Scaffold(
      body: Stack(
        children: <Widget>[
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Column(
                    children: <Widget>[
                      GameTopBar(
                        level: _puzzle.id,
                        levelLabel: 'Испытание ★2',
                        score: _score,
                        onBack: () => Navigator.of(context).pop(),
                        onSettings: () =>
                            SettingsSheet.show(context, widget.settings),
                      ),
                      const SizedBox(height: 6),
                      LivesPill(lives: _lives, skin: skin),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7959AE).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '★ По 2 питомца на цвет, строку и столбец • Не касаются',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.isDark
                                ? const Color(0xFFD6C4F7)
                                : const Color(0xFF5D3F90),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // 2-slot pet tracker per color region
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppTheme.subtleShadow,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: <Widget>[
                            for (var reg = 0; reg < _puzzle.size; reg++)
                              Builder(
                                builder: (_) {
                                  final count = StarBattleRules
                                      .countPetsInRegion(_puzzle, _pets, reg);
                                  final col = theme.regionColor(reg);
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Container(
                                        width: 18,
                                        height: 18,
                                        decoration: BoxDecoration(
                                          color: count >= 2
                                              ? col
                                              : col.withValues(alpha: 0.35),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          border: Border.all(
                                            color: col,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '$count',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                              color: count >= 2
                                                  ? Colors.white
                                                  : theme.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final boardPx = constraints.maxWidth;
                                final cellGap = 2.4;
                                return Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: AppTheme.softShadow,
                                  ),
                                  child: GestureDetector(
                                    onPanStart: (d) {
                                      final c = _coordFromOffset(
                                        d.localPosition,
                                        boardPx - 12,
                                      );
                                      if (c == null || _pets.contains(c)) {
                                        return;
                                      }
                                      _swipeActive = true;
                                      _swipePaintCross =
                                          !_manualCrosses.contains(c);
                                      _pushUndo();
                                    },
                                    onPanUpdate: (d) {
                                      if (!_swipeActive) return;
                                      final c = _coordFromOffset(
                                        d.localPosition,
                                        boardPx - 12,
                                      );
                                      if (c == null ||
                                          _pets.contains(c) ||
                                          autoCrosses.contains(c)) {
                                        return;
                                      }
                                      final changed = _swipePaintCross
                                          ? _manualCrosses.add(c)
                                          : _manualCrosses.remove(c);
                                      if (changed) {
                                        widget.feedback?.tapCross();
                                        setState(() {});
                                      }
                                    },
                                    onPanEnd: (_) => _swipeActive = false,
                                    child: GridView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: _puzzle.size,
                                            mainAxisSpacing: cellGap,
                                            crossAxisSpacing: cellGap,
                                          ),
                                      itemCount: _puzzle.size * _puzzle.size,
                                      itemBuilder: (context, idx) {
                                        final r = idx ~/ _puzzle.size;
                                        final c = idx % _puzzle.size;
                                        final coord = CellCoord(r, c);
                                        final color = theme.regionColor(
                                          _puzzle.regionAt(r, c),
                                        );
                                        final hasPet = _pets.contains(coord);
                                        final hasCross =
                                            allCrosses.contains(coord);
                                        final isWrong =
                                            _wrongCrosses.contains(coord);
                                        final isHintT =
                                            _activeHint?.target == coord;
                                        final isHintE = _activeHint
                                                ?.highlightCells
                                                .contains(coord) ??
                                            false;
                                        final hintTargetColor =
                                            switch (_activeHint?.kind) {
                                              HintKind.placePet =>
                                                const Color(0xFF1B8A4E),
                                              HintKind.wrongCross =>
                                                const Color(0xFFD97706),
                                              _ => const Color(0xFFC62828),
                                            };
                                        final dimForHint =
                                            _activeHint != null &&
                                            !isHintT &&
                                            !isHintE;
                                        final isNote = _notes.contains(coord) &&
                                            !hasPet &&
                                            !hasCross;
                                        final isErr = _errorCell == coord;

                                        return GestureDetector(
                                          onTap: () => _onTapCell(coord),
                                          onDoubleTap: () =>
                                              _onDoubleTapCell(coord),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isErr
                                                  ? Color.lerp(
                                                      color,
                                                      AppColors.danger,
                                                      0.4,
                                                    )
                                                  : (dimForHint
                                                        ? Color.lerp(
                                                            color,
                                                            const Color(
                                                              0xFF5A403A,
                                                            ),
                                                            0.34,
                                                          )
                                                        : color),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: isHintT
                                                  ? Border.all(
                                                      color: Colors.white,
                                                      width: 2.5,
                                                    )
                                                  : (isHintE
                                                        ? Border.all(
                                                            color: const Color(
                                                              0xFF3B241E,
                                                            ),
                                                            width: 2.4,
                                                          )
                                                        : null),
                                            ),
                                            foregroundDecoration: isHintT
                                                ? BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                    border: Border.all(
                                                      color: hintTargetColor,
                                                      width: 2.8,
                                                    ),
                                                  )
                                                : null,
                                            child: hasPet
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.all(2),
                                                    child: AnimatedPetHead(
                                                      skin: skin,
                                                      seed: r * 11 + c * 5,
                                                    ),
                                                  )
                                                : (hasCross
                                                      ? AnimatedCrossMark(
                                                          color: isWrong
                                                              ? const Color(
                                                                  0xFFD92626,
                                                                )
                                                              : Colors.white,
                                                        )
                                                      : (isNote
                                                            ? Center(
                                                                child:
                                                                    Container(
                                                                  width: 9,
                                                                  height: 9,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: Colors
                                                                        .white
                                                                        .withValues(
                                                                          alpha:
                                                                              0.9,
                                                                        ),
                                                                    shape: BoxShape
                                                                        .circle,
                                                                  ),
                                                                ),
                                                              )
                                                            : null)),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (_activeHint != null) ...<Widget>[
                        const SizedBox(height: 8),
                        HintCard(
                          hint: _activeHint!,
                          onClose: () => setState(_clearHint),
                        ),
                      ],
                      const SizedBox(height: 10),
                      GameToolbar(
                        canUndo: _undoStack.isNotEmpty,
                        canRedo: _redoStack.isNotEmpty,
                        noteMode: _noteMode,
                        onToggleNote: () =>
                            setState(() => _noteMode = !_noteMode),
                        onUndo: _undo,
                        onRedo: _redo,
                        onHint: _requestHint,
                        onRestart: () => setState(_loadCurrent),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_showConfetti) const IgnorePointer(child: ConfettiOverlay()),
        ],
      ),
    );
  }
}
