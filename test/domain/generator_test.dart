import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';

void main() {
  group('PuzzleGenerator', () {
    test('generates valid unique logical puzzles for sizes 5..9', () {
      final generator = PuzzleGenerator(random: Random(12345));

      for (final size in <int>[5, 6, 7, 8, 9]) {
        final puzzle = generator.generate(
          id: size,
          size: size,
          allowSingleCell: false,
          requireLogical: true,
        );

        expect(puzzle.size, size);
        expect(PuzzleRules.areRegionsConnected(puzzle.regions), isTrue);
        expect(PuzzleRules.hasSingleCellRegion(puzzle.regions), isFalse);
        expect(PuzzleSolver.hasUniqueSolution(puzzle.regions), isTrue);
        expect(PuzzleRules.isSolved(puzzle, puzzle.solutionCoords), isTrue);
        expect(LogicalSolver.solve(puzzle.regions).solved, isTrue);
      }
    });

    test('boardSizeForLevel follows progressive campaign curve', () {
      expect(PuzzleGenerator.boardSizeForLevel(1), 5);
      expect(PuzzleGenerator.boardSizeForLevel(6), 5);
      expect(PuzzleGenerator.boardSizeForLevel(7), 6);
      expect(PuzzleGenerator.boardSizeForLevel(15), 7);
      expect(PuzzleGenerator.boardSizeForLevel(27), 8);
      expect(PuzzleGenerator.boardSizeForLevel(41), 9);
    });
  });
}
