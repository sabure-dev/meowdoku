import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/feedback/feedback_service.dart';
import '../game/domain/domain.dart';
import '../game/presentation/widgets/confetti_overlay.dart';
import '../game/presentation/widgets/game_result_dialog.dart';
import '../game/presentation/widgets/game_toolbar.dart';
import '../game/presentation/widgets/game_top_bar.dart';
import '../game/presentation/widgets/hint_card.dart';
import '../game/presentation/widgets/lives_pill.dart';
import '../game/presentation/widgets/puzzle_board.dart';
import '../game/state/saved_level_session.dart';
import '../settings/app_settings_controller.dart';
import '../settings/settings_sheet.dart';

/// Full playable **2-Star Battle** screen reusing the exact lush [PuzzleBoard]
/// (entrance wave, press squish, stroke-by-stroke X, pet bursts, 2-step hints).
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
  late Puzzle _boardProxy;

  Set<CellCoord> _pets = <CellCoord>{};
  Set<CellCoord> _manualCrosses = <CellCoord>{};
  Set<CellCoord> _wrongCrosses = <CellCoord>{};
  Set<CellCoord> _notes = <CellCoord>{};
  bool _noteMode = false;
  int _lives = 3;
  int _mistakes = 0;
  int _score = 0;
  int _streak = 0;
  int _boardEpoch = 0;
  int _errorPulseId = 0;
  CellCoord? _errorCell;
  Timer? _errorTimer;
  bool _showConfetti = false;
  bool _won = false;
  bool _lost = false;

  // Logical hint state (supports 2-step reveal just like solo mode).
  HintSuggestion? _activeHint;
  bool _hintRevealed = false;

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

  int get _sessionKey => 100000 + _puzzle.id;

  void _saveSession() {
    if (_won || _lost) return;
    widget.settings.saveLevelSession(
      SavedLevelSession(
        levelId: _sessionKey,
        pets: _pets.toList(growable: false),
        manualCrosses: _manualCrosses.toList(growable: false),
        wrongCrosses: _wrongCrosses.toList(growable: false),
        lives: _lives,
        score: _score,
        mistakes: _mistakes,
        streak: _streak,
        elapsedSeconds: _sw.elapsed.inSeconds,
      ),
    );
  }

  void _loadCurrent() {
    _puzzle = widget.puzzles[_index];
    _boardProxy = Puzzle(
      id: _puzzle.id,
      size: _puzzle.size,
      regions: _puzzle.regions,
      solution: List<int>.filled(_puzzle.size, 0),
      difficulty: _puzzle.difficulty,
    );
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
    final saved = widget.settings.savedSessionFor(_sessionKey);
    if (saved != null && saved.hasAnyMarks) {
      _pets.addAll(saved.pets);
      _manualCrosses.addAll(saved.manualCrosses);
      _wrongCrosses.addAll(saved.wrongCrosses);
      _lives = saved.lives.clamp(1, 3);
      _score = saved.score;
      _mistakes = saved.mistakes;
      _streak = saved.streak;
    }
    _boardEpoch++;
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
    _hintRevealed = false;
  }

  bool _onSingleTap(CellCoord coord) {
    if (_won || _lost || _pets.contains(coord)) return false;
    if (_autoCrosses.contains(coord) &&
        !_manualCrosses.contains(coord) &&
        !_wrongCrosses.contains(coord)) {
      return false;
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
    _saveSession();
    return true;
  }

  void _onDoubleTap(CellCoord coord, {required bool revertLastCrossToggle}) {
    if (_won || _lost) return;
    if (revertLastCrossToggle && _undoStack.isNotEmpty) {
      final prev = _undoStack.removeLast();
      _pets = prev.$1;
      _manualCrosses = prev.$2;
      _notes = prev.$3;
      _score = prev.$4;
      _streak = prev.$5;
    }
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
        _errorPulseId++;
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
      widget.settings.clearLevelSession(_sessionKey);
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
      _saveSession();
    }
  }

  void _onSwipeStart(CellCoord coord) {
    if (_won || _lost || _pets.contains(coord)) return;
    if (_autoCrosses.contains(coord) && !_manualCrosses.contains(coord)) return;
    _swipeActive = true;
    _swipePaintCross = !_manualCrosses.contains(coord);
    _pushUndo();
    _onSwipeUpdate(coord);
  }

  void _onSwipeUpdate(CellCoord coord) {
    if (!_swipeActive || _won || _lost) return;
    if (_pets.contains(coord) || _autoCrosses.contains(coord)) return;
    final changed = _swipePaintCross
        ? _manualCrosses.add(coord)
        : _manualCrosses.remove(coord);
    if (changed) {
      _notes.remove(coord);
      widget.feedback?.tapCross();
      setState(() {});
    }
  }

  void _requestHint() {
    if (_won || _lost) return;
    widget.feedback?.hintRequested();
    if (widget.settings.twoStepHints && _activeHint != null && !_hintRevealed) {
      setState(() => _hintRevealed = true);
      return;
    }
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
              'Сложный шаг — попробуйте проверить узкую зону и запросить подсказку снова.',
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
      _hintRevealed = !widget.settings.twoStepHints;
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

  @override
  Widget build(BuildContext context) {
    final theme = widget.settings.activeTheme;
    final skin = widget.settings.activeSkin;
    final allCrosses = <CellCoord>{
      ..._autoCrosses,
      ..._manualCrosses,
      ..._wrongCrosses,
    };
    final hint = _activeHint;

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
                          color: const Color(0xFF7959AE).withValues(alpha: 0.14),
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
                      Expanded(
                        child: Center(
                          child: PuzzleBoard(
                            puzzle: _boardProxy,
                            pets: _pets,
                            crosses: allCrosses,
                            wrongCrosses: _wrongCrosses,
                            notes: _notes,
                            skin: skin,
                            colorTheme: theme,
                            ceramicTiles: widget.settings.isCeramicTiles,
                            boardEpoch: _boardEpoch,
                            petsPerRegion: _puzzle.petsPerUnit,
                            errorCell: _errorCell,
                            errorPulseId: _errorPulseId,
                            hintTarget: _hintRevealed ? hint?.target : null,
                            hintKind: _hintRevealed ? hint?.kind : null,
                            hintHighlightCells:
                                hint?.highlightCells ?? const <CellCoord>{},
                            onSingleTap: _onSingleTap,
                            onDoubleTap: _onDoubleTap,
                            onSwipeStart: _onSwipeStart,
                            onSwipeUpdate: _onSwipeUpdate,
                            onSwipeEnd: () => _swipeActive = false,
                          ),
                        ),
                      ),
                      if (hint != null) ...<Widget>[
                        const SizedBox(height: 10),
                        HintCard(
                          hint: hint,
                          isNudgeOnly: !_hintRevealed,
                          onReveal: () => setState(() => _hintRevealed = true),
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
                        onRestart: () {
                          widget.settings.clearLevelSession(_sessionKey);
                          setState(_loadCurrent);
                        },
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
