import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';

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

  group('HintEngine', () {
    test('returns forced pet hint when only one cell remains in a region', () {
      final hint = HintEngine.nextHint(
        puzzle: puzzle,
        placedPets: <CellCoord>{const CellCoord(0, 1), const CellCoord(1, 3)},
      );

      expect(hint, isNotNull);
      expect(hint!.kind, HintKind.placePet);
      expect(puzzle.isSolutionCell(hint.target.row, hint.target.col), isTrue);
      expect(hint.messageRu, isNotEmpty);
    });

    test('returns null when puzzle is already complete', () {
      final hint = HintEngine.nextHint(
        puzzle: puzzle,
        placedPets: puzzle.solutionCoords.toSet(),
      );
      expect(hint, isNull);
    });

    test('always suggests a valid move on generated 9x9 puzzles', () {
      final generated = PuzzleGenerator().generate(id: 50, size: 9);
      final hint = HintEngine.nextHint(
        puzzle: generated,
        placedPets: const <CellCoord>{},
      );

      expect(hint, isNotNull);
      if (hint!.kind == HintKind.placePet) {
        expect(
          generated.isSolutionCell(hint.target.row, hint.target.col),
          isTrue,
        );
      } else {
        expect(
          generated.isSolutionCell(hint.target.row, hint.target.col),
          isFalse,
        );
      }
    });
  });
}
