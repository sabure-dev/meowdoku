import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:meowdoku/features/game/domain/domain.dart';

void main() {
  group('StarBattle (2 pets per region, row, col)', () {
    test('generator produces unique 8x8 puzzle with valid solution', () {
      final gen = StarBattleGenerator(random: Random(42));
      final puzzle = gen.generate(id: 1, size: 8, petsPerUnit: 2);

      expect(puzzle.solution.length, 16);
      expect(StarBattleRules.isSolved(puzzle, puzzle.solution.toSet()), isTrue);
      expect(
        StarBattleSolver.hasUniqueSolution(puzzle.regions, petsPerUnit: 2),
        isTrue,
      );
    });

    test('bundled 200-level star_battle.json pack is 100% valid', () {
      final file = File('assets/levels/star_battle.json');
      expect(file.existsSync(), isTrue);
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final list = raw['levels']! as List<Object?>;
      expect(list.length, 200);

      for (final item in list) {
        final p = StarBattlePuzzle.fromJson(item! as Map<String, Object?>);
        expect(p.petsPerUnit, 2);
        expect(p.solution.length, p.size * 2);
        expect(StarBattleRules.isSolved(p, p.solution.toSet()), isTrue);
      }
    });

    test('autoCrossCells blocks neighbors always and full units at 2 pets', () {
      final file = File('assets/levels/star_battle.json');
      final raw = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final first = StarBattlePuzzle.fromJson(
        (raw['levels']! as List<Object?>).first! as Map<String, Object?>,
      );
      final onePet = <CellCoord>{first.solution.first};
      final blocked1 = StarBattleRules.autoCrossCells(first, onePet);
      // With only 1 pet in the row, far-away cells in the same row stay open!
      final row = onePet.first.row;
      final farCol = (onePet.first.col + 4) % first.size;
      expect(blocked1.contains(CellCoord(row, farCol)), isFalse);
      // With 2 pets in the same row, entire row gets auto-crossed!
      final sameRow = first.solution.where((c) => c.row == row).toSet();
      expect(sameRow.length, 2);
      final blocked2 = StarBattleRules.autoCrossCells(first, sameRow);
      for (var c = 0; c < first.size; c++) {
        final coord = CellCoord(row, c);
        if (!sameRow.contains(coord)) {
          expect(blocked2.contains(coord), isTrue);
        }
      }
    });
  });
}
