import 'models/cell_coord.dart';
import 'models/puzzle.dart';

/// Action suggested by [HintEngine].
enum HintKind { placePet, eliminateCross, wrongCross }

/// Human-friendly logical hint explaining *why* a move is forced.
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

  /// Exact cells that justify the deduction (shown with evidence outline).
  final Set<CellCoord> highlightCells;
}

/// Pure Dart logical hint engine (zero random guessing).
///
/// Follows human deduction order:
/// 1. Single candidate in region / row / column
/// 2. Pointing line (region confined to 1 row or column)
/// 3. Line claiming (row/col confined to 1 region)
/// 4. Region neighborhood (all candidates of a region attack a cell)
/// 5. Line subsets (2 or 3 regions confined to 2 or 3 rows/columns)
/// 6. 1-step contradiction proof (placing pet at X leaves a line/color empty)
class HintEngine {
  const HintEngine._();

  static HintSuggestion? nextHint({
    required Puzzle puzzle,
    required Set<CellCoord> placedPets,
    Set<CellCoord> crossedCells = const <CellCoord>{},
  }) {
    final size = puzzle.size;
    if (placedPets.length >= size) return null;

    final alive = List<List<bool>>.generate(
      size,
      (_) => List<bool>.filled(size, true),
    );
    final placedRows = List<bool>.filled(size, false);
    final placedCols = List<bool>.filled(size, false);
    final placedRegs = List<bool>.filled(size, false);

    for (final pet in placedPets) {
      _markPetPlaced(puzzle, alive, placedRows, placedCols, placedRegs, pet);
    }

    // 1. Check whether the player's own manual X marks caused a dead end
    // (0 remaining cells in an unplaced region, row, or column).
    final userAlive = alive
        .map((row) => List<bool>.from(row))
        .toList(growable: false);
    for (final cross in crossedCells) {
      if (puzzle.isInBounds(cross.row, cross.col)) {
        userAlive[cross.row][cross.col] = false;
      }
    }
    final wrongCrossHint = _detectMistakenCrossDeadEnd(
      puzzle,
      userAlive,
      placedRows,
      placedCols,
      placedRegs,
      crossedCells,
    );
    if (wrongCrossHint != null) return wrongCrossHint;

    // 2. Always derive forward deductions strictly from placed pets (ignoring
    // unverified manual X marks) so spamming X can never cheat the hint into
    // handing out a free "only 1 cell left" answer.
    return _findSingle(puzzle, alive, placedRows, placedCols, placedRegs) ??
        _findPointingLine(puzzle, alive, placedRegs) ??
        _findLineClaiming(puzzle, alive, placedRows, placedCols) ??
        _findNeighborhood(puzzle, alive, placedRegs) ??
        _findSubsetLines(puzzle, alive, placedRegs) ??
        _findContradiction(puzzle, alive, placedRows, placedCols, placedRegs);
  }

  /// Detects when player's manual X marks leave a region/row/col with zero
  /// available cells and points to the mistaken X without giving away a win.
  static HintSuggestion? _detectMistakenCrossDeadEnd(
    Puzzle puzzle,
    List<List<bool>> userAlive,
    List<bool> placedRows,
    List<bool> placedCols,
    List<bool> placedRegs,
    Set<CellCoord> crossedCells,
  ) {
    final size = puzzle.size;
    final wrongManual = crossedCells
        .where((c) => puzzle.isInBounds(c.row, c.col) && puzzle.isSolutionCell(c.row, c.col))
        .toList(growable: false);
    if (wrongManual.isEmpty) return null;

    // Empty unplaced region?
    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      if (_regionCandidates(puzzle, userAlive, reg).isEmpty) {
        final culprit = wrongManual.firstWhere(
          (c) => puzzle.regionAtCoord(c) == reg,
          orElse: () => wrongManual.first,
        );
        return HintSuggestion(
          target: culprit,
          kind: HintKind.wrongCross,
          messageRu:
              'В отмеченном цвете не осталось свободных клеток — кажется, здесь стоит лишний X. '
              'Попробуйте убрать его и перепроверить.',
          highlightCells: puzzle.cellsInRegion(reg).toSet(),
        );
      }
    }

    // Empty unplaced row?
    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      var any = false;
      for (var c = 0; c < size; c++) {
        if (userAlive[r][c]) {
          any = true;
          break;
        }
      }
      if (!any) {
        final culprit = wrongManual.firstWhere(
          (c) => c.row == r,
          orElse: () => wrongManual.first,
        );
        return HintSuggestion(
          target: culprit,
          kind: HintKind.wrongCross,
          messageRu:
              'В строке ${r + 1} не осталось свободных клеток — среди крестиков есть ошибка. '
              'Попробуйте убрать отмеченный X.',
          highlightCells: <CellCoord>{
            for (var c = 0; c < size; c++) CellCoord(r, c),
          },
        );
      }
    }

    // Empty unplaced column?
    for (var c = 0; c < size; c++) {
      if (placedCols[c]) continue;
      var any = false;
      for (var r = 0; r < size; r++) {
        if (userAlive[r][c]) {
          any = true;
          break;
        }
      }
      if (!any) {
        final culprit = wrongManual.firstWhere(
          (cell) => cell.col == c,
          orElse: () => wrongManual.first,
        );
        return HintSuggestion(
          target: culprit,
          kind: HintKind.wrongCross,
          messageRu:
              'В столбце ${c + 1} не осталось свободных клеток — среди крестиков есть ошибка. '
              'Попробуйте убрать отмеченный X.',
          highlightCells: <CellCoord>{
            for (var r = 0; r < size; r++) CellCoord(r, c),
          },
        );
      }
    }

    return null;
  }

  static void _markPetPlaced(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRows,
    List<bool> placedCols,
    List<bool> placedRegs,
    CellCoord pet,
  ) {
    final size = puzzle.size;
    final reg = puzzle.regionAtCoord(pet);
    placedRows[pet.row] = true;
    placedCols[pet.col] = true;
    placedRegs[reg] = true;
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
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (puzzle.regionAt(r, c) == reg) alive[r][c] = false;
      }
    }
  }

  static HintSuggestion? _findSingle(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRows,
    List<bool> placedCols,
    List<bool> placedRegs,
  ) {
    final size = puzzle.size;

    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      final cands = _regionCandidates(puzzle, alive, reg);
      if (cands.length == 1) {
        return HintSuggestion(
          target: cands.first,
          kind: HintKind.placePet,
          messageRu:
              'В выделенном цвете осталась единственная свободная клетка — ставьте сюда питомца.',
          highlightCells: puzzle.cellsInRegion(reg).toSet(),
        );
      }
    }

    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      final cands = <CellCoord>[
        for (var c = 0; c < size; c++)
          if (alive[r][c]) CellCoord(r, c),
      ];
      if (cands.length == 1) {
        return HintSuggestion(
          target: cands.first,
          kind: HintKind.placePet,
          messageRu:
              'В строке ${r + 1} осталась всего 1 доступная клетка — ставьте сюда питомца.',
          highlightCells: <CellCoord>{
            for (var c = 0; c < size; c++) CellCoord(r, c),
          },
        );
      }
    }

    for (var c = 0; c < size; c++) {
      if (placedCols[c]) continue;
      final cands = <CellCoord>[
        for (var r = 0; r < size; r++)
          if (alive[r][c]) CellCoord(r, c),
      ];
      if (cands.length == 1) {
        return HintSuggestion(
          target: cands.first,
          kind: HintKind.placePet,
          messageRu:
              'В столбце ${c + 1} осталась всего 1 доступная клетка — ставьте сюда питомца.',
          highlightCells: <CellCoord>{
            for (var r = 0; r < size; r++) CellCoord(r, c),
          },
        );
      }
    }

    return null;
  }

  static HintSuggestion? _findPointingLine(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRegs,
  ) {
    final size = puzzle.size;
    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      final cands = _regionCandidates(puzzle, alive, reg);
      if (cands.isEmpty) continue;
      final rows = cands.map((e) => e.row).toSet();
      final cols = cands.map((e) => e.col).toSet();

      if (rows.length == 1) {
        final targetRow = rows.first;
        for (var c = 0; c < size; c++) {
          if (puzzle.regionAt(targetRow, c) != reg && alive[targetRow][c]) {
            return HintSuggestion(
              target: CellCoord(targetRow, c),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Все свободные клетки отмеченного цвета лежат в строке ${targetRow + 1}. '
                  'Значит, в остальных клетках этой строки ставим X.',
              highlightCells: cands.toSet(),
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
                  'Все свободные клетки отмеченного цвета лежат в столбце ${targetCol + 1}. '
                  'Значит, в остальных клетках этого столбца ставим X.',
              highlightCells: cands.toSet(),
            );
          }
        }
      }
    }
    return null;
  }

  static HintSuggestion? _findLineClaiming(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRows,
    List<bool> placedCols,
  ) {
    final size = puzzle.size;

    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      final cands = <CellCoord>[
        for (var c = 0; c < size; c++)
          if (alive[r][c]) CellCoord(r, c),
      ];
      final regs = cands.map(puzzle.regionAtCoord).toSet();
      if (regs.length == 1) {
        final reg = regs.first;
        for (var rr = 0; rr < size; rr++) {
          if (rr == r) continue;
          for (var cc = 0; cc < size; cc++) {
            if (puzzle.regionAt(rr, cc) == reg && alive[rr][cc]) {
              return HintSuggestion(
                target: CellCoord(rr, cc),
                kind: HintKind.eliminateCross,
                messageRu:
                    'Все свободные клетки строки ${r + 1} относятся к одному цвету — '
                    'питомец этого цвета точно там, поэтому здесь ставим X.',
                highlightCells: cands.toSet(),
              );
            }
          }
        }
      }
    }

    for (var c = 0; c < size; c++) {
      if (placedCols[c]) continue;
      final cands = <CellCoord>[
        for (var r = 0; r < size; r++)
          if (alive[r][c]) CellCoord(r, c),
      ];
      final regs = cands.map(puzzle.regionAtCoord).toSet();
      if (regs.length == 1) {
        final reg = regs.first;
        for (var rr = 0; rr < size; rr++) {
          for (var cc = 0; cc < size; cc++) {
            if (cc == c) continue;
            if (puzzle.regionAt(rr, cc) == reg && alive[rr][cc]) {
              return HintSuggestion(
                target: CellCoord(rr, cc),
                kind: HintKind.eliminateCross,
                messageRu:
                    'Все свободные клетки столбца ${c + 1} относятся к одному цвету — '
                    'питомец этого цвета точно там, поэтому здесь ставим X.',
                highlightCells: cands.toSet(),
              );
            }
          }
        }
      }
    }

    return null;
  }

  static HintSuggestion? _findNeighborhood(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRegs,
  ) {
    final size = puzzle.size;
    for (var reg = 0; reg < size; reg++) {
      if (placedRegs[reg]) continue;
      final cands = _regionCandidates(puzzle, alive, reg);
      if (cands.isEmpty || cands.length > 5) continue;

      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (!alive[r][c] || puzzle.regionAt(r, c) == reg) continue;
          final cell = CellCoord(r, c);
          final attacksAll = cands.every(
            (cand) => cand.row == r || cand.col == c || cand.touches(cell),
          );
          if (attacksAll) {
            return HintSuggestion(
              target: cell,
              kind: HintKind.eliminateCross,
              messageRu:
                  'Какая бы из отмеченных клеток этого цвета ни получила питомца, '
                  'она заблокирует указанную клетку — значит, здесь точно X.',
              highlightCells: cands.toSet(),
            );
          }
        }
      }
    }
    return null;
  }

  static HintSuggestion? _findSubsetLines(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRegs,
  ) {
    final size = puzzle.size;
    final activeRegs = <int>[
      for (var reg = 0; reg < size; reg++)
        if (!placedRegs[reg]) reg,
    ];

    for (final k in <int>[2, 3]) {
      if (activeRegs.length < k + 1) continue;
      final rowHint = _findSubset(puzzle, alive, activeRegs, k, true);
      if (rowHint != null) return rowHint;
      final colHint = _findSubset(puzzle, alive, activeRegs, k, false);
      if (colHint != null) return colHint;
    }
    return null;
  }

  static HintSuggestion? _findSubset(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<int> activeRegs,
    int k,
    bool byRow,
  ) {
    final size = puzzle.size;
    final chosen = <int>[];
    final regLines = <int, Set<int>>{
      for (final reg in activeRegs)
        reg: _regionCandidates(puzzle, alive, reg)
            .map((e) => byRow ? e.row : e.col)
            .toSet(),
    };

    HintSuggestion? search(int start, Set<int> unionLines) {
      if (chosen.length == k) {
        if (unionLines.length != k) return null;
        final chosenSet = chosen.toSet();
        for (final line in unionLines) {
          for (var other = 0; other < size; other++) {
            final r = byRow ? line : other;
            final c = byRow ? other : line;
            if (!chosenSet.contains(puzzle.regionAt(r, c)) && alive[r][c]) {
              final lineList = (unionLines.toList()..sort())
                  .map((i) => '${i + 1}')
                  .join(', ');
              final evidence = <CellCoord>{
                for (final reg in chosen)
                  ..._regionCandidates(puzzle, alive, reg),
              };
              return HintSuggestion(
                target: CellCoord(r, c),
                kind: HintKind.eliminateCross,
                messageRu: byRow
                    ? 'Эти $k цвета помещаются только в строках $lineList — '
                          'все остальные клетки в этих строках свободны от питомцев, ставьте X.'
                    : 'Эти $k цвета помещаются только в столбцах $lineList — '
                          'все остальные клетки в этих столбцах свободны от питомцев, ставьте X.',
                highlightCells: evidence,
              );
            }
          }
        }
        return null;
      }

      for (var i = start; i <= activeRegs.length - (k - chosen.length); i++) {
        final reg = activeRegs[i];
        final lines = regLines[reg]!;
        if (lines.isEmpty || lines.length > k) continue;
        final nextUnion = <int>{...unionLines, ...lines};
        if (nextUnion.length > k) continue;
        chosen.add(reg);
        final hit = search(i + 1, nextUnion);
        chosen.removeLast();
        if (hit != null) return hit;
      }
      return null;
    }

    return search(0, <int>{});
  }

  /// 1-step contradiction proof: shows a concrete rule break if a pet were
  /// placed in a wrong candidate cell.
  static HintSuggestion? _findContradiction(
    Puzzle puzzle,
    List<List<bool>> alive,
    List<bool> placedRows,
    List<bool> placedCols,
    List<bool> placedRegs,
  ) {
    final size = puzzle.size;
    for (var r = 0; r < size; r++) {
      if (placedRows[r]) continue;
      for (var c = 0; c < size; c++) {
        if (!alive[r][c] || puzzle.isSolutionCell(r, c)) continue;

        final testAlive = alive
            .map((row) => List<bool>.from(row))
            .toList(growable: false);
        final testRows = List<bool>.from(placedRows);
        final testCols = List<bool>.from(placedCols);
        final testRegs = List<bool>.from(placedRegs);
        _markPetPlaced(
          puzzle,
          testAlive,
          testRows,
          testCols,
          testRegs,
          CellCoord(r, c),
        );

        for (var reg = 0; reg < size; reg++) {
          if (!testRegs[reg] &&
              _regionCandidates(puzzle, testAlive, reg).isEmpty) {
            return HintSuggestion(
              target: CellCoord(r, c),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Если поставить питомца сюда, у отмеченного цвета не останется '
                  'ни одной доступной клетки — значит, здесь точно X.',
              highlightCells: _regionCandidates(puzzle, alive, reg).toSet(),
            );
          }
        }
        for (var rr = 0; rr < size; rr++) {
          if (!testRows[rr] &&
              !<bool>[for (var cc = 0; cc < size; cc++) testAlive[rr][cc]]
                  .contains(true)) {
            return HintSuggestion(
              target: CellCoord(r, c),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Если поставить питомца сюда, строка ${rr + 1} останется без '
                  'доступных клеток — значит, здесь точно X.',
              highlightCells: <CellCoord>{
                for (var cc = 0; cc < size; cc++)
                  if (alive[rr][cc]) CellCoord(rr, cc),
              },
            );
          }
        }
        for (var cc = 0; cc < size; cc++) {
          if (!testCols[cc] &&
              !<bool>[for (var rr = 0; rr < size; rr++) testAlive[rr][cc]]
                  .contains(true)) {
            return HintSuggestion(
              target: CellCoord(r, c),
              kind: HintKind.eliminateCross,
              messageRu:
                  'Если поставить питомца сюда, столбец ${cc + 1} останется без '
                  'доступных клеток — значит, здесь точно X.',
              highlightCells: <CellCoord>{
                for (var rr = 0; rr < size; rr++)
                  if (alive[rr][cc]) CellCoord(rr, cc),
              },
            );
          }
        }
      }
    }

    return null;
  }

  static List<CellCoord> _regionCandidates(
    Puzzle puzzle,
    List<List<bool>> alive,
    int regionId,
  ) {
    final size = puzzle.size;
    final out = <CellCoord>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (puzzle.regionAt(r, c) == regionId && alive[r][c]) {
          out.add(CellCoord(r, c));
        }
      }
    }
    return out;
  }
}
