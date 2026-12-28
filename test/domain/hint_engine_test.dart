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

    test('detects mistaken manual X dead-end without revealing pet answer', () {
      // Cross out ALL cells in region 0: (0,0) and (0,1) — where (0,1) is true.
      final hint = HintEngine.nextHint(
        puzzle: puzzle,
        placedPets: const <CellCoord>{},
        crossedCells: <CellCoord>{
          const CellCoord(0, 0),
          const CellCoord(0, 1),
        },
      );

      expect(hint, isNotNull);
      expect(hint!.kind, HintKind.wrongCross);
      expect(hint.target, const CellCoord(0, 1));
      expect(hint.messageRu, contains('лишний X'));
    });

    test('never suggests putting X on a cell that already has an X', () {
      // On this generated 5x5, cross out the first hinted X target and verify
      // the next hint NEVER picks that already-crossed cell again.
      final generated = PuzzleGenerator().generate(id: 1, size: 5);
      final crossed = <CellCoord>{};

      for (var step = 0; step < 5; step++) {
        final hint = HintEngine.nextHint(
          puzzle: generated,
          placedPets: const <CellCoord>{},
          crossedCells: crossed,
        );
        if (hint == null || hint.kind != HintKind.eliminateCross) break;
        expect(crossed, isNot(contains(hint.target)));
        crossed.add(hint.target);
      }
    });

    test('always returns real logical proof (never lazy guess) on 5..9 boards',
        () {
      final generator = PuzzleGenerator();
      for (final size in <int>[5, 6, 7, 8, 9]) {
        final generated = generator.generate(id: size, size: size);
        final hint = HintEngine.nextHint(
          puzzle: generated,
          placedPets: const <CellCoord>{},
        );

        expect(hint, isNotNull);
        expect(hint!.messageRu, isNot(contains('попробуйте')));
        expect(hint.highlightCells, isNotEmpty);
        if (hint.kind == HintKind.placePet) {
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
      }
    });

    test('advances past already-crossed claiming/subset/contradiction (lvl 402)',
        () {
      // Exact board state reported from Samsung screenshot on Level 402 (9x9).
      final lvl402 = Puzzle(
        id: 402,
        size: 9,
        difficulty: Difficulty.expert,
        regions: const <List<int>>[
          <int>[3, 3, 3, 3, 3, 4, 2, 2, 2],
          <int>[5, 7, 7, 3, 3, 4, 4, 4, 2],
          <int>[5, 7, 7, 7, 3, 3, 0, 0, 0],
          <int>[5, 7, 7, 7, 7, 6, 0, 0, 0],
          <int>[5, 5, 7, 7, 7, 6, 6, 1, 1],
          <int>[5, 7, 7, 6, 7, 6, 6, 6, 1],
          <int>[5, 5, 8, 6, 7, 6, 6, 6, 1],
          <int>[8, 5, 8, 6, 6, 6, 6, 1, 1],
          <int>[8, 8, 8, 8, 1, 1, 1, 1, 1],
        ],
        solution: const <int>[5, 8, 4, 6, 2, 0, 3, 7, 1],
      );
      const board = <String>[
        'XXXXX.XX.',
        'XXXXXX.X.',
        'XXXXPXXXX',
        'XXXXXX..X',
        '....XXXXX',
        '....XXXXX',
        '....XXXXX',
        '.X..XXX.X',
        '....X...X',
      ];
      final pets = <CellCoord>{};
      final crossed = <CellCoord>{};
      for (var r = 0; r < 9; r++) {
        for (var c = 0; c < 9; c++) {
          if (board[r][c] == 'P') pets.add(CellCoord(r, c));
          if (board[r][c] == 'X') crossed.add(CellCoord(r, c));
        }
      }

      final hint = HintEngine.nextHint(
        puzzle: lvl402,
        placedPets: pets,
        crossedCells: crossed,
      );
      expect(hint, isNotNull);
      if (hint!.kind == HintKind.eliminateCross) {
        expect(crossed, isNot(contains(hint.target)));
        expect(
          lvl402.isSolutionCell(hint.target.row, hint.target.col),
          isFalse,
        );
      } else if (hint.kind == HintKind.placePet) {
        expect(
          lvl402.isSolutionCell(hint.target.row, hint.target.col),
          isTrue,
        );
      }
    });
  });
}
