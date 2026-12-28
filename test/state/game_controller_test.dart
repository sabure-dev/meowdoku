import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';
import 'package:meowdoku/features/game/state/game_controller.dart';
import 'package:meowdoku/features/game/state/saved_level_session.dart';

void main() {
  final puzzle = Puzzle(
    id: 1,
    size: 4,
    regions: const <List<int>>[
      <int>[0, 0, 1, 1],
      <int>[2, 2, 1, 1],
      <int>[2, 3, 3, 3],
      <int>[2, 3, 3, 3],
    ],
    solution: const <int>[1, 3, 0, 2],
    difficulty: Difficulty.easy,
  );

  group('GameController', () {
    test('toggleCross flips manual X and supports undo/redo', () {
      final ctrl = GameController(puzzle: puzzle);
      const cell = CellCoord(0, 0);

      expect(ctrl.toggleCross(cell), isTrue);
      expect(ctrl.cellAt(0, 0).manualCross, isTrue);
      expect(ctrl.canUndo, isTrue);

      ctrl.undo();
      expect(ctrl.cellAt(0, 0).manualCross, isFalse);
      expect(ctrl.canRedo, isTrue);

      ctrl.redo();
      expect(ctrl.cellAt(0, 0).manualCross, isTrue);
    });

    test('swipe paints multiple X marks as a single undo step', () {
      final ctrl = GameController(puzzle: puzzle);

      ctrl.beginSwipe(const CellCoord(0, 0));
      ctrl.updateSwipe(const CellCoord(0, 1));
      ctrl.updateSwipe(const CellCoord(0, 2));
      ctrl.endSwipe();

      expect(ctrl.cellAt(0, 0).manualCross, isTrue);
      expect(ctrl.cellAt(0, 1).manualCross, isTrue);
      expect(ctrl.cellAt(0, 2).manualCross, isTrue);

      // Entire swipe reverts in one undo.
      ctrl.undo();
      expect(ctrl.cellAt(0, 0).manualCross, isFalse);
      expect(ctrl.cellAt(0, 1).manualCross, isFalse);
      expect(ctrl.cellAt(0, 2).manualCross, isFalse);
    });

    test('auto-X preserves manual X marks when pet is removed', () {
      final ctrl = GameController(puzzle: puzzle, autoCrossEnabled: true);
      const manualCell = CellCoord(0, 0);
      const petCell = CellCoord(0, 1);

      ctrl.toggleCross(manualCell);
      ctrl.togglePet(petCell);

      expect(ctrl.cellAt(0, 1).hasPet, isTrue);
      expect(ctrl.cellAt(0, 2).showsCross, isTrue);
      expect(ctrl.cellAt(0, 0).manualCross, isTrue);
      expect(ctrl.cellAt(0, 0).autoCrossCount, 1);

      // Remove pet -> auto-X clears, manual X remains.
      ctrl.togglePet(petCell);
      expect(ctrl.cellAt(0, 1).hasPet, isFalse);
      expect(ctrl.cellAt(0, 2).showsCross, isFalse);
      expect(ctrl.cellAt(0, 0).autoCrossCount, 0);
      expect(ctrl.cellAt(0, 0).manualCross, isTrue);
      expect(ctrl.cellAt(0, 0).showsCross, isTrue);
    });

    test('strict mode loses 1 fish on wrong pet and loses game at 0', () {
      final ctrl = GameController(puzzle: puzzle, softMode: false);

      ctrl.togglePet(const CellCoord(0, 0)); // wrong
      expect(ctrl.lives, 2);
      expect(ctrl.mistakes, 1);
      expect(ctrl.errorCell, const CellCoord(0, 0));
      expect(ctrl.cellAt(0, 0).hasPet, isFalse);
      expect(ctrl.cellAt(0, 0).wrongCross, isTrue);
      expect(ctrl.wrongCrosses, contains(const CellCoord(0, 0)));

      ctrl.togglePet(const CellCoord(0, 2)); // wrong
      expect(ctrl.lives, 1);
      ctrl.togglePet(const CellCoord(0, 3)); // wrong -> lost
      expect(ctrl.lives, 0);
      expect(ctrl.status, GameStatus.lost);

      ctrl.continueWithRefilledLives();
      expect(ctrl.lives, 3);
      expect(ctrl.status, GameStatus.playing);
    });

    test('double-tap rollback does not leave stray manual X under pet', () {
      final ctrl = GameController(puzzle: puzzle);
      const petCell = CellCoord(0, 1);

      final toggled = ctrl.toggleCross(petCell); // first tap of double-tap
      expect(toggled, isTrue);
      ctrl.togglePet(petCell, revertLastCrossToggle: true); // second tap

      expect(ctrl.cellAt(0, 1).hasPet, isTrue);
      expect(ctrl.cellAt(0, 1).manualCross, isFalse);

      // Single undo reverts straight to empty board.
      ctrl.undo();
      expect(ctrl.cellAt(0, 1).hasPet, isFalse);
      expect(ctrl.cellAt(0, 1).manualCross, isFalse);
      expect(ctrl.canUndo, isFalse);
    });

    test('soft mode rejects wrong pet without spending lives', () {
      final ctrl = GameController(puzzle: puzzle, softMode: true);

      ctrl.togglePet(const CellCoord(0, 0)); // wrong cell
      expect(ctrl.lives, 3);
      expect(ctrl.mistakes, 1);
      expect(ctrl.errorCell, const CellCoord(0, 0));
      expect(ctrl.cellAt(0, 0).hasPet, isFalse);
      expect(ctrl.status, GameStatus.playing);

      // Even after many mistakes in soft mode, player does not lose.
      ctrl.togglePet(const CellCoord(0, 2));
      ctrl.togglePet(const CellCoord(0, 3));
      ctrl.togglePet(const CellCoord(1, 0));
      expect(ctrl.lives, 3);
      expect(ctrl.status, GameStatus.playing);
    });

    test('requestHint suggests a valid cell and clears after placement', () {
      final ctrl = GameController(puzzle: puzzle);
      final hint = ctrl.requestHint();

      expect(hint, isNotNull);
      expect(ctrl.activeHint, isNotNull);
      expect(ctrl.hintsUsed, 1);

      ctrl.togglePet(puzzle.solutionCoords.first);
      expect(ctrl.activeHint, isNull);
    });

    test('placing full unique solution triggers win and clean bonus', () {
      final ctrl = GameController(puzzle: puzzle);

      for (final coord in puzzle.solutionCoords) {
        ctrl.togglePet(coord);
      }

      expect(ctrl.status, GameStatus.won);
      expect(ctrl.score, greaterThan(0));
      expect(ctrl.completedRegions.length, puzzle.size);
    });

    test('exportSession and restoreSession round-trip full board state', () {
      final ctrl = GameController(puzzle: puzzle, autoCrossEnabled: true);
      ctrl.toggleCross(const CellCoord(0, 0));
      ctrl.togglePet(const CellCoord(0, 1)); // valid pet + auto-X
      ctrl.togglePet(const CellCoord(1, 0)); // wrong -> red X, lives = 2

      final json = ctrl.exportSession().toJson();
      final decoded = SavedLevelSession.fromJson(json);

      final restored = GameController(puzzle: puzzle, autoCrossEnabled: true);
      restored.restoreSession(decoded);

      expect(restored.cellAt(0, 1).hasPet, isTrue);
      expect(restored.cellAt(0, 0).manualCross, isTrue);
      expect(restored.cellAt(1, 0).wrongCross, isTrue);
      expect(restored.cellAt(0, 2).hasAutoCross, isTrue);
      expect(restored.lives, 2);
      expect(restored.mistakes, 1);
      expect(restored.score, ctrl.score);
    });

    test('setManualCross is idempotent for deterministic co-op swipe sync', () {
      final ctrl = GameController(puzzle: puzzle);
      ctrl.setManualCross(const CellCoord(0, 0), true);
      ctrl.setManualCross(const CellCoord(0, 0), true); // duplicate packet
      expect(ctrl.cellAt(0, 0).manualCross, isTrue);

      ctrl.setManualCross(const CellCoord(0, 0), false);
      expect(ctrl.cellAt(0, 0).manualCross, isFalse);
    });

    test('toggling autoCrossEnabled rebuilds auto-crosses dynamically', () {
      final ctrl = GameController(puzzle: puzzle, autoCrossEnabled: false);
      ctrl.togglePet(const CellCoord(0, 1));
      expect(ctrl.cellAt(0, 2).autoCrossCount, 0);

      ctrl.setAutoCrossEnabled(true);
      expect(ctrl.cellAt(0, 2).autoCrossCount, 1);

      ctrl.setAutoCrossEnabled(false);
      expect(ctrl.cellAt(0, 2).autoCrossCount, 0);
    });
  });
}
