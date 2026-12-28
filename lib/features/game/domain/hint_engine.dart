import 'models/cell_coord.dart';
import 'models/puzzle.dart';

/// Action suggested by [HintEngine].
enum HintKind { placePet, eliminateCross }

/// Human-friendly logical hint pointing to the next verifiable move.
class HintSuggestion {
  const HintSuggestion({
    required this.target,
    required this.kind,
    required this.messageRu,
    this.highlightCells = const <CellCoord>{},
  });

  final CellCoord target;
  final HintKind kind;
  final String messageRu;
  final Set<CellCoord> highlightCells;
}

/// Pure Dart hint engine that explains the next logical step on the board.
class HintEngine {
  const HintEngine._();

  static HintSuggestion? nextHint({
    required Puzzle puzzle,
    required Set<CellCoord> placedPets,
    Set<CellCoord> crossedCells = const <CellCoord>{},
  }) {
    final size = puzzle.size;
    if (placedPets.length >= size) return null;

    // Build currently available candidate cells from placed pets + manual X.
    final alive = List<List<bool>>.generate(
      size,
      (_) => List<bool>.filled(size, true),
    );
    final placedRows = List<bool>.filled(size, false);
    final placedCols = List<bool>.filled(size, false);
    final placedRegs = List<bool>.filled(size, false);

    for (final pet in placedPets) {
      placedRows[pet.row] = true;
      placedCols[pet.col] = true;
      placedRegs[puzzle.regionAtCoord(pet)] = true;
      for (var i = 0; i < size; i++) {
        alive[pet.row][i] = false;
        alive[i][pet.col] = false;
      }
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          final nr = pet.row + dr;
          final nc = pet.col + dc;
          if (puzzle.isInBounds(nr, nc)) alive[nr][nc] = false;
        }
      }
      final reg = puzzle.regionAtCoord(pet);
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (puzzle.regionAt(r, c) == reg) alive[r][c] = false;
        }
      }
    }

    // Also respect manual X only when they don't contradict the true solution.
    for (final cross in crossedCells) {
      if (puzzle.isInBounds(cross.row, cross.col) &&
          !puzzle.isSolutionCell(cross.row, cross.col)) {
        alive[cross.row][cross.col] = false;
      }
    }

    // 1. Check single candidate left in any unplaced region.
    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      final candidates = <CellCoord>[];
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (puzzle.regionAt(r, c) == reg && alive[r][c]) {
            candidates.add(CellCoord(r, c));
          }
        }
      }
      if (candidates.length == 1) {
        final target = candidates.first;
        return HintSuggestion(
          target: target,
          kind: HintKind.placePet,
          messageRu:
              'В этом цвете осталась всего 1 свободная клетка — здесь точно питомец!',
          highlightCells: puzzle.cellsInRegion(reg).toSet(),
        );
      }
    }

    // 2. Check single candidate left in any unplaced row.
    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      final candidates = <CellCoord>[];
      for (var c = 0; c < size; c++) {
        if (alive[r][c]) candidates.add(CellCoord(r, c));
      }
      if (candidates.length == 1) {
        return HintSuggestion(
          target: candidates.first,
          kind: HintKind.placePet,
          messageRu:
              'В строке ${r + 1} осталась всего 1 доступная клетка!',
          highlightCells: <CellCoord>{
            for (var c = 0; c < size; c++) CellCoord(r, c),
          },
        );
      }
    }

    // 3. Check single candidate left in any unplaced column.
    for (var c = 0; c < size; c++) {
      if (placedCols[c]) continue;
      final candidates = <CellCoord>[];
      for (var r = 0; r < size; r++) {
        if (alive[r][c]) candidates.add(CellCoord(r, c));
      }
      if (candidates.length == 1) {
        return HintSuggestion(
          target: candidates.first,
          kind: HintKind.placePet,
          messageRu:
              'В столбце ${c + 1} осталась всего 1 доступная клетка!',
          highlightCells: <CellCoord>{
            for (var r = 0; r < size; r++) CellCoord(r, c),
          },
        );
      }
    }

    // 4. Pointing line deduction: region candidates all lie in 1 row or col.
    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      final rows = <int>{};
      final cols = <int>{};
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (puzzle.regionAt(r, c) == reg && alive[r][c]) {
            rows.add(r);
            cols.add(c);
          }
        }
      }
      if (rows.length == 1) {
        final targetRow = rows.first;
        for (var c = 0; c < size; c++) {
          if (puzzle.regionAt(targetRow, c) != reg && alive[targetRow][c]) {
            return HintSuggestion(
              target: CellCoord(targetRow, c),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Этот цвет помещается только в строке ${targetRow + 1} — значит, здесь можно поставить X.',
              highlightCells: puzzle.cellsInRegion(reg).toSet(),
            );
          }
        }
      }
      if (cols.length == 1) {
        final targetCol = cols.first;
        for (var r = 0; r < size; r++) {
          if (puzzle.regionAt(r, targetCol) != reg && alive[r][targetCol]) {
            return HintSuggestion(
              target: CellCoord(r, targetCol),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Этот цвет помещается только в столбце ${targetCol + 1} — значит, здесь можно поставить X.',
              highlightCells: puzzle.cellsInRegion(reg).toSet(),
            );
          }
        }
      }
    }

    // 5. Friendly fallback: highlight the unplaced solution cell in the
    // smallest remaining region so the player never gets completely stuck.
    CellCoord? bestTarget;
    var bestRegionSize = size * size + 1;
    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      final target = CellCoord(r, puzzle.solution[r]);
      final reg = puzzle.regionAtCoord(target);
      var count = 0;
      for (var rr = 0; rr < size; rr++) {
        for (var cc = 0; cc < size; cc++) {
          if (puzzle.regionAt(rr, cc) == reg && alive[rr][cc]) count++;
        }
      }
      if (count < bestRegionSize) {
        bestRegionSize = count;
        bestTarget = target;
      }
    }

    if (bestTarget == null) return null;
    return HintSuggestion(
      target: bestTarget,
      kind: HintKind.placePet,
      messageRu: 'Подсказка: попробуйте поставить питомца в выделенную клетку.',
      highlightCells: puzzle
          .cellsInRegion(puzzle.regionAtCoord(bestTarget))
          .toSet(),
    );
  }
}
