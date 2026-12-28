import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';

void main() {
  final samplePuzzle = Puzzle(
    id: 1,
    size: 5,
    regions: const <List<int>>[
      <int>[0, 0, 1, 1, 1],
      <int>[0, 0, 1, 2, 2],
      <int>[3, 0, 2, 2, 2],
      <int>[3, 3, 3, 4, 4],
      <int>[3, 4, 4, 4, 4],
    ],
    solution: const <int>[0, 2, 4, 1, 3],
    difficulty: Difficulty.easy,
  );

  group('PuzzleRules', () {
    test('detects row, column, region, and adjacency conflicts', () {
      final conflicts = PuzzleRules.findConflicts(
        samplePuzzle,
        const <CellCoord>[
          CellCoord(0, 0),
          CellCoord(0, 1), // row, region 0, adjacent
          CellCoord(1, 0), // col, region 0, adjacent
        ],
      );

      final types = conflicts.map((c) => c.type).toSet();
      expect(types, contains(ConflictType.row));
      expect(types, contains(ConflictType.column));
      expect(types, contains(ConflictType.region));
      expect(types, contains(ConflictType.adjacent));
    });

    test('isSolved accepts valid full placement', () {
      expect(
        PuzzleRules.isSolved(samplePuzzle, samplePuzzle.solutionCoords),
        isTrue,
      );
    });

    test('isSolved rejects incomplete placement', () {
      expect(
        PuzzleRules.isSolved(
          samplePuzzle,
          samplePuzzle.solutionCoords.take(4),
        ),
        isFalse,
      );
    });

    test('autoCrossCells covers row, col, 8 neighbors, and region', () {
      final pet = const CellCoord(1, 2); // region 1
      final crossed = PuzzleRules.autoCrossCells(samplePuzzle, pet);

      expect(crossed, isNot(contains(pet)));
      // Same row and column
      expect(crossed, contains(const CellCoord(1, 0)));
      expect(crossed, contains(const CellCoord(1, 4)));
      expect(crossed, contains(const CellCoord(0, 2)));
      expect(crossed, contains(const CellCoord(4, 2)));
      // Diagonal neighbors
      expect(crossed, contains(const CellCoord(0, 1)));
      expect(crossed, contains(const CellCoord(2, 3)));
      // Rest of region 1
      expect(crossed, contains(const CellCoord(0, 4)));
      // Unrelated safe cell
      expect(crossed, isNot(contains(const CellCoord(3, 0))));
    });

    test('areRegionsConnected validates connected and disconnected grids', () {
      expect(PuzzleRules.areRegionsConnected(samplePuzzle.regions), isTrue);

      final disconnected = <List<int>>[
        <int>[0, 1, 1, 2],
        <int>[1, 1, 0, 2],
        <int>[3, 3, 2, 2],
        <int>[3, 3, 3, 2],
      ];
      expect(PuzzleRules.areRegionsConnected(disconnected), isFalse);
    });

    test('hasSingleCellRegion detects isolated 1-cell region', () {
      expect(PuzzleRules.hasSingleCellRegion(samplePuzzle.regions), isFalse);

      final withSingle = <List<int>>[
        <int>[0, 1, 1, 1],
        <int>[1, 1, 2, 2],
        <int>[3, 2, 2, 2],
        <int>[3, 3, 3, 2],
      ];
      expect(PuzzleRules.hasSingleCellRegion(withSingle), isTrue);
    });
  });
}
