import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';

void main() {
  group('PuzzleSolver', () {
    test('detects ambiguous board with multiple solutions', () {
      // Every region is a full row -> many valid non-touching permutations.
      final ambiguous = <List<int>>[
        <int>[0, 0, 0, 0, 0],
        <int>[1, 1, 1, 1, 1],
        <int>[2, 2, 2, 2, 2],
        <int>[3, 3, 3, 3, 3],
        <int>[4, 4, 4, 4, 4],
      ];
      final solutions = PuzzleSolver.findSolutions(ambiguous, limit: 2);
      expect(solutions.length, 2);
      expect(PuzzleSolver.hasUniqueSolution(ambiguous), isFalse);
    });

    test('finds exact unique solution when only one exists', () {
      // On 4x4 only two non-touching placements exist: [1,3,0,2] and [2,0,3,1].
      // These regions accept only [1,3,0,2] (the other puts two pets in reg 3).
      final uniqueRegions = <List<int>>[
        <int>[0, 0, 1, 1],
        <int>[2, 2, 1, 1],
        <int>[2, 3, 3, 3],
        <int>[2, 3, 3, 3],
      ];
      final solutions = PuzzleSolver.findSolutions(uniqueRegions, limit: 2);
      expect(solutions.length, 1);
      expect(solutions.first, <int>[1, 3, 0, 2]);

      final puzzle = Puzzle(
        id: 1,
        size: 4,
        regions: uniqueRegions,
        solution: solutions.first,
        difficulty: Difficulty.easy,
      );
      expect(PuzzleRules.isSolved(puzzle, puzzle.solutionCoords), isTrue);
    });

    test('returns 0 solutions for unsolvable board', () {
      // Region 0 and 1 share only row 0 -> impossible to place both.
      final impossible = <List<int>>[
        <int>[0, 0, 1, 1],
        <int>[2, 2, 2, 2],
        <int>[2, 2, 3, 3],
        <int>[3, 3, 3, 3],
      ];
      expect(PuzzleSolver.findSolutions(impossible, limit: 2), isEmpty);
    });

    test('Puzzle JSON serialization round-trips cleanly', () {
      final generator = PuzzleGenerator(random: Random(42));
      final puzzle = generator.generate(id: 7, size: 6);
      final roundTrip = Puzzle.fromJson(puzzle.toJson());

      expect(roundTrip.id, puzzle.id);
      expect(roundTrip.size, puzzle.size);
      expect(roundTrip.difficulty, puzzle.difficulty);
      expect(roundTrip.regions, puzzle.regions);
      expect(roundTrip.solution, puzzle.solution);
    });
  });
}
