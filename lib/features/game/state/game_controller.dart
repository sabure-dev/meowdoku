import 'package:flutter/foundation.dart';

import '../domain/domain.dart';
import 'cell_state.dart';
import 'saved_level_session.dart';

/// Current lifecycle status of a single puzzle session.
enum GameStatus { playing, won, lost }

class _BoardSnapshot {
  _BoardSnapshot({
    required List<List<CellState>> grid,
    required this.score,
    required this.streak,
  }) : grid = grid
            .map((row) => List<CellState>.from(row, growable: false))
            .toList(growable: false);

  final List<List<CellState>> grid;
  final int score;
  final int streak;
}

/// Manages active game board state, gestures, auto-X, undo/redo, lives, score.
class GameController extends ChangeNotifier {
  GameController({
    required Puzzle puzzle,
    int initialScore = 0,
    this._autoCrossEnabled = true,
    this._softMode = false,
    this.maxLives = 3,
  }) : _puzzle = puzzle,
       _score = initialScore,
       _lives = maxLives,
       _grid = _emptyGrid(puzzle.size);

  final int maxLives;

  Puzzle _puzzle;
  List<List<CellState>> _grid;
  bool _autoCrossEnabled;
  bool _softMode;
  bool _noteMode = false;
  int _lives;
  int _score;
  int _mistakes = 0;
  int _streak = 0;
  GameStatus _status = GameStatus.playing;
  CellCoord? _errorCell;
  int _errorPulseId = 0;
  int _boardEpoch = 0;
  HintSuggestion? _activeHint;
  int _hintStage = 0; // 0 = none, 1 = soft nudge, 2 = full explanation
  int _hintsUsed = 0;
  Set<CellCoord> _conflictCells = const <CellCoord>{};

  final List<_BoardSnapshot> _undoStack = <_BoardSnapshot>[];
  final List<_BoardSnapshot> _redoStack = <_BoardSnapshot>[];

  // Active swipe gesture state.
  bool _swipeActive = false;
  bool _swipePaintCross = true;
  bool _swipeChanged = false;
  _BoardSnapshot? _swipeStartSnapshot;

  Puzzle get puzzle => _puzzle;
  bool get autoCrossEnabled => _autoCrossEnabled;
  bool get softMode => _softMode;
  bool get noteMode => _noteMode;

  Set<CellCoord> get notes {
    final result = <CellCoord>{};
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].showsNote) result.add(CellCoord(r, c));
      }
    }
    return result;
  }

  void toggleNoteMode() {
    _noteMode = !_noteMode;
    notifyListeners();
  }

  void clearNotes() {
    var any = false;
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].noteDot) {
          _grid[r][c] = _grid[r][c].copyWith(noteDot: false);
          any = true;
        }
      }
    }
    if (any) notifyListeners();
  }
  int get lives => _lives;
  int get score => _score;
  int get mistakes => _mistakes;
  int get streak => _streak;
  GameStatus get status => _status;
  CellCoord? get errorCell => _errorCell;
  int get errorPulseId => _errorPulseId;
  int get boardEpoch => _boardEpoch;
  HintSuggestion? get activeHint => _activeHint;
  int get hintStage => _hintStage;
  bool get isHintRevealed => _activeHint != null && _hintStage >= 2;
  int get hintsUsed => _hintsUsed;
  Set<CellCoord> get conflictCells => _conflictCells;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  CellState cellAt(int row, int col) => _grid[row][col];

  Set<CellCoord> get pets {
    final result = <CellCoord>{};
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].hasPet) result.add(CellCoord(r, c));
      }
    }
    return result;
  }

  Set<CellCoord> get crosses {
    final result = <CellCoord>{};
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].showsCross) result.add(CellCoord(r, c));
      }
    }
    return result;
  }

  Set<CellCoord> get wrongCrosses {
    final result = <CellCoord>{};
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].wrongCross && !_grid[r][c].hasPet) {
          result.add(CellCoord(r, c));
        }
      }
    }
    return result;
  }

  Set<CellCoord> get manualCrosses {
    final result = <CellCoord>{};
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].manualCross && !_grid[r][c].hasPet) {
          result.add(CellCoord(r, c));
        }
      }
    }
    return result;
  }

  Set<int> get completedRegions {
    final result = <int>{};
    for (final pet in pets) {
      result.add(_puzzle.regionAtCoord(pet));
    }
    return result;
  }

  static List<List<CellState>> _emptyGrid(int size) {
    return List<List<CellState>>.generate(
      size,
      (_) => List<CellState>.filled(size, const CellState()),
    );
  }

  _BoardSnapshot _takeSnapshot() {
    return _BoardSnapshot(grid: _grid, score: _score, streak: _streak);
  }

  void _pushUndo(_BoardSnapshot snapshot) {
    _undoStack.add(snapshot);
    _redoStack.clear();
  }

  /// Exports the current board state for persistence across restarts/reloads.
  SavedLevelSession exportSession({int elapsedSeconds = 0}) {
    return SavedLevelSession(
      levelId: _puzzle.id,
      pets: pets.toList(growable: false),
      manualCrosses: manualCrosses.toList(growable: false),
      wrongCrosses: wrongCrosses.toList(growable: false),
      lives: _lives,
      score: _score,
      mistakes: _mistakes,
      streak: _streak,
      elapsedSeconds: elapsedSeconds,
    );
  }

  /// Restores a previously saved session onto the matching puzzle.
  void restoreSession(SavedLevelSession session) {
    if (session.levelId != _puzzle.id) return;
    _grid = _emptyGrid(_puzzle.size);
    for (final c in session.manualCrosses) {
      if (_puzzle.isInBounds(c.row, c.col)) {
        _grid[c.row][c.col] = _grid[c.row][c.col].copyWith(manualCross: true);
      }
    }
    for (final c in session.wrongCrosses) {
      if (_puzzle.isInBounds(c.row, c.col)) {
        _grid[c.row][c.col] = _grid[c.row][c.col].copyWith(wrongCross: true);
      }
    }
    for (final p in session.pets) {
      if (_puzzle.isInBounds(p.row, p.col)) {
        _grid[p.row][p.col] = _grid[p.row][p.col].copyWith(hasPet: true);
      }
    }
    _lives = session.lives.clamp(1, maxLives);
    _score = session.score;
    _mistakes = session.mistakes;
    _streak = session.streak;
    _status = GameStatus.playing;
    _errorCell = null;
    _activeHint = null;
    _undoStack.clear();
    _redoStack.clear();
    _rebuildAutoCrosses();
    _recomputeConflicts();
    _checkWin();
    notifyListeners();
  }

  /// Loads a new [puzzle], optionally preserving accumulated [score].
  void loadPuzzle(Puzzle next, {bool resetScore = false}) {
    _puzzle = next;
    _grid = _emptyGrid(next.size);
    _lives = maxLives;
    if (resetScore) _score = 0;
    _mistakes = 0;
    _streak = 0;
    _status = GameStatus.playing;
    _errorCell = null;
    _boardEpoch++;
    _activeHint = null;
    _hintsUsed = 0;
    _conflictCells = const <CellCoord>{};
    _undoStack.clear();
    _redoStack.clear();
    _resetSwipeState();
    notifyListeners();
  }

  /// Restarts the current puzzle with full lives.
  void restart() {
    loadPuzzle(_puzzle, resetScore: false);
  }

  /// Refills lives so player can keep going after losing all fish.
  void continueWithRefilledLives() {
    if (_status != GameStatus.lost) return;
    _lives = maxLives;
    _status = GameStatus.playing;
    _errorCell = null;
    notifyListeners();
  }

  /// Single tap handler: toggles a manual X on empty/manual-crossed cells.
  /// Returns true when the cell state actually changed.
  bool toggleCross(CellCoord coord) {
    if (_status != GameStatus.playing) return false;
    if (!_puzzle.isInBounds(coord.row, coord.col)) return false;
    final cell = _grid[coord.row][coord.col];
    if (cell.hasPet) return false;
    if (cell.hasAutoCross && !cell.manualCross && !cell.wrongCross) {
      return false;
    }

    _pushUndo(_takeSnapshot());
    if (_noteMode && !cell.wrongCross && !cell.manualCross) {
      _grid[coord.row][coord.col] = cell.copyWith(noteDot: !cell.noteDot);
      _errorCell = null;
      notifyListeners();
      return true;
    }
    if (cell.wrongCross) {
      _grid[coord.row][coord.col] = cell.copyWith(
        wrongCross: false,
        manualCross: false,
        noteDot: false,
      );
      _errorCell = null;
      notifyListeners();
      return true;
    }
    final nextManualCross = !cell.manualCross;
    _grid[coord.row][coord.col] = cell.copyWith(
      manualCross: nextManualCross,
      noteDot: false,
    );
    _errorCell = null;
    if (nextManualCross &&
        _activeHint?.kind == HintKind.eliminateCross &&
        _activeHint?.target == coord) {
      _activeHint = null;
    } else if (!nextManualCross &&
        _activeHint?.kind == HintKind.wrongCross &&
        _activeHint?.target == coord) {
      _activeHint = null;
    }
    notifyListeners();
    return true;
  }

  /// Idempotently sets manual X state on [coord] (used for deterministic
  /// multiplayer Co-op sync so swipes and erases never invert out of sync).
  void setManualCross(CellCoord coord, bool value) {
    if (_status != GameStatus.playing) return;
    if (!_puzzle.isInBounds(coord.row, coord.col)) return;
    final cell = _grid[coord.row][coord.col];
    if (cell.hasPet) return;
    if (cell.manualCross == value && !cell.wrongCross) return;

    _grid[coord.row][coord.col] = cell.copyWith(
      manualCross: value,
      wrongCross: false,
    );
    _errorCell = null;
    if (value &&
        _activeHint?.kind == HintKind.eliminateCross &&
        _activeHint?.target == coord) {
      _activeHint = null;
    } else if (!value &&
        _activeHint?.kind == HintKind.wrongCross &&
        _activeHint?.target == coord) {
      _activeHint = null;
    }
    notifyListeners();
  }

  /// Applies a full remote board state snapshot (for Co-op undo/redo/restart).
  void applyRemoteSession(SavedLevelSession snapshot) {
    if (snapshot.levelId != _puzzle.id) return;
    _grid = _emptyGrid(_puzzle.size);
    for (final c in snapshot.manualCrosses) {
      if (_puzzle.isInBounds(c.row, c.col)) {
        _grid[c.row][c.col] = _grid[c.row][c.col].copyWith(manualCross: true);
      }
    }
    for (final c in snapshot.wrongCrosses) {
      if (_puzzle.isInBounds(c.row, c.col)) {
        _grid[c.row][c.col] = _grid[c.row][c.col].copyWith(wrongCross: true);
      }
    }
    for (final p in snapshot.pets) {
      if (_puzzle.isInBounds(p.row, p.col)) {
        _grid[p.row][p.col] = _grid[p.row][p.col].copyWith(hasPet: true);
      }
    }
    _lives = snapshot.lives.clamp(1, maxLives);
    _score = snapshot.score;
    _mistakes = snapshot.mistakes;
    _streak = snapshot.streak;
    _status = GameStatus.playing;
    _errorCell = null;
    _activeHint = null;
    _rebuildAutoCrosses();
    _recomputeConflicts();
    _checkWin();
    notifyListeners();
  }

  /// Double tap handler: places or removes a pet on [coord].
  ///
  /// When [revertLastCrossToggle] is true, collapses the preceding single-tap
  /// X toggle on the same cell so double-tap feels snappy without leaving a
  /// stray manual X underneath the pet.
  void togglePet(CellCoord coord, {bool revertLastCrossToggle = false}) {
    if (_status != GameStatus.playing) return;
    if (!_puzzle.isInBounds(coord.row, coord.col)) return;

    // Undo the immediate first tap's manual X flip if requested.
    if (revertLastCrossToggle && _undoStack.isNotEmpty) {
      final prev = _undoStack.removeLast();
      _grid = prev.grid
          .map((row) => List<CellState>.from(row, growable: false))
          .toList(growable: false);
      _score = prev.score;
      _streak = prev.streak;
    }

    final cell = _grid[coord.row][coord.col];
    if (cell.hasPet) {
      _pushUndo(_takeSnapshot());
      _grid[coord.row][coord.col] = cell.copyWith(hasPet: false);
      if (_autoCrossEnabled) _applyAutoCrossDelta(coord, -1);
      _errorCell = null;
      _recomputeConflicts();
      notifyListeners();
      return;
    }

    // Always validate against the unique solution; soft mode only skips
    // spending lives (fish) so players cannot place pets arbitrarily.
    if (!_puzzle.isSolutionCell(coord.row, coord.col)) {
      _mistakes++;
      _streak = 0;
      if (!_softMode) {
        _lives = (_lives - 1).clamp(0, maxLives);
      }
      // Leave a red X on the mistaken cell so the player sees where it failed.
      _grid[coord.row][coord.col] = cell.copyWith(
        hasPet: false,
        wrongCross: true,
        manualCross: false,
      );
      _errorCell = coord;
      _errorPulseId++;
      if (!_softMode && _lives == 0) _status = GameStatus.lost;
      notifyListeners();
      return;
    }

    _pushUndo(_takeSnapshot());
    _grid[coord.row][coord.col] = cell.copyWith(hasPet: true, noteDot: false);
    if (_autoCrossEnabled) _applyAutoCrossDelta(coord, 1);
    _errorCell = null;
    _activeHint = null;

    _streak++;
    _score += 10 + (_puzzle.size - 5).clamp(0, 5) * 2 + (_streak - 1) * 2;

    _recomputeConflicts();
    _checkWin();
    notifyListeners();
  }

  /// Starts a swipe gesture to paint or erase manual X marks.
  void beginSwipe(CellCoord start) {
    if (_status != GameStatus.playing) return;
    if (!_puzzle.isInBounds(start.row, start.col)) return;
    final cell = _grid[start.row][start.col];
    if (cell.hasPet) return;
    if (cell.hasAutoCross && !cell.manualCross) return;

    _swipeActive = true;
    _swipePaintCross = !cell.manualCross;
    _swipeChanged = false;
    _swipeStartSnapshot = _takeSnapshot();
    _applySwipeCell(start);
  }

  /// Continues an active swipe gesture over [coord].
  void updateSwipe(CellCoord coord) {
    if (!_swipeActive || _status != GameStatus.playing) return;
    if (!_puzzle.isInBounds(coord.row, coord.col)) return;
    _applySwipeCell(coord);
  }

  /// Ends the active swipe gesture, committing one Undo entry if changed.
  void endSwipe() {
    if (!_swipeActive) return;
    if (_swipeChanged && _swipeStartSnapshot != null) {
      _pushUndo(_swipeStartSnapshot!);
    }
    _resetSwipeState();
    notifyListeners();
  }

  void _applySwipeCell(CellCoord coord) {
    final cell = _grid[coord.row][coord.col];
    if (cell.hasPet) return;
    if (_swipePaintCross && cell.hasAutoCross && !cell.manualCross) return;
    if (cell.manualCross == _swipePaintCross) return;

    _grid[coord.row][coord.col] = cell.copyWith(manualCross: _swipePaintCross);
    _swipeChanged = true;
    _errorCell = null;
    notifyListeners();
  }

  void _resetSwipeState() {
    _swipeActive = false;
    _swipeChanged = false;
    _swipeStartSnapshot = null;
  }

  /// Clears all manual X marks while preserving placed pets and auto-X.
  void clearManualCrosses() {
    if (_status != GameStatus.playing) return;
    var any = false;
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].manualCross) {
          any = true;
          break;
        }
      }
      if (any) break;
    }
    if (!any) return;

    _pushUndo(_takeSnapshot());
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        if (_grid[r][c].manualCross) {
          _grid[r][c] = _grid[r][c].copyWith(manualCross: false);
        }
      }
    }
    notifyListeners();
  }

  void undo() {
    if (_undoStack.isEmpty || _status != GameStatus.playing) return;
    _redoStack.add(_takeSnapshot());
    final prev = _undoStack.removeLast();
    _grid = prev.grid;
    _score = prev.score;
    _streak = prev.streak;
    _errorCell = null;
    _recomputeConflicts();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty || _status != GameStatus.playing) return;
    _undoStack.add(_takeSnapshot());
    final next = _redoStack.removeLast();
    _grid = next.grid;
    _score = next.score;
    _streak = next.streak;
    _errorCell = null;
    _recomputeConflicts();
    _checkWin();
    notifyListeners();
  }

  void setAutoCrossEnabled(bool enabled) {
    if (_autoCrossEnabled == enabled) return;
    _autoCrossEnabled = enabled;
    _rebuildAutoCrosses();
    notifyListeners();
  }

  void setSoftMode(bool enabled) {
    if (_softMode == enabled) return;
    _softMode = enabled;
    _errorCell = null;
    _recomputeConflicts();
    notifyListeners();
  }

  /// Requests a logical hint for the current board state.
  ///
  /// When [twoStep] is true, the first tap shows a soft area nudge
  /// (`hintStage == 1`) and tapping again reveals the exact cell & proof
  /// (`hintStage == 2`).
  HintSuggestion? requestHint({bool twoStep = false}) {
    if (_status != GameStatus.playing) return null;
    if (twoStep && _activeHint != null && _hintStage == 1) {
      _hintStage = 2;
      notifyListeners();
      return _activeHint;
    }
    final hint = HintEngine.nextHint(
      puzzle: _puzzle,
      placedPets: pets,
      crossedCells: <CellCoord>{...manualCrosses, ...wrongCrosses},
    );
    if (hint != null) {
      _activeHint = hint;
      _hintStage = twoStep ? 1 : 2;
      _hintsUsed++;
      notifyListeners();
    }
    return hint;
  }

  void revealActiveHint() {
    if (_activeHint == null || _hintStage >= 2) return;
    _hintStage = 2;
    notifyListeners();
  }

  void clearHint() {
    if (_activeHint == null) return;
    _activeHint = null;
    _hintStage = 0;
    notifyListeners();
  }

  void clearErrorHighlight() {
    if (_errorCell == null) return;
    _errorCell = null;
    notifyListeners();
  }

  void _applyAutoCrossDelta(CellCoord pet, int delta) {
    final targets = PuzzleRules.autoCrossCells(_puzzle, pet);
    for (final t in targets) {
      final cell = _grid[t.row][t.col];
      final nextCount = (cell.autoCrossCount + delta).clamp(0, 99);
      _grid[t.row][t.col] = cell.copyWith(autoCrossCount: nextCount);
    }
  }

  void _rebuildAutoCrosses() {
    for (var r = 0; r < _puzzle.size; r++) {
      for (var c = 0; c < _puzzle.size; c++) {
        _grid[r][c] = _grid[r][c].copyWith(autoCrossCount: 0);
      }
    }
    if (!_autoCrossEnabled) return;
    for (final pet in pets) {
      _applyAutoCrossDelta(pet, 1);
    }
  }

  void _recomputeConflicts() {
    if (!_softMode) {
      _conflictCells = const <CellCoord>{};
      return;
    }
    final conflicts = PuzzleRules.findConflicts(_puzzle, pets);
    final cells = <CellCoord>{};
    for (final c in conflicts) {
      cells.add(c.first);
      cells.add(c.second);
    }
    _conflictCells = cells;
  }

  void _checkWin() {
    if (!PuzzleRules.isSolved(_puzzle, pets)) return;
    _status = GameStatus.won;
    final cleanBonus = _mistakes == 0 ? 50 + _puzzle.size * 5 : 20;
    _score += cleanBonus;
  }
}
