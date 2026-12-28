import 'models/cell_coord.dart';

/// Human-style deduction technique used by [LogicalSolver].
enum LogicalTechnique {
  /// Only one candidate left in a region, row, or column.
  nakedSingle(1),

  /// All candidates of a region lie in one row/col, ruling out the rest of it.
  regionPointingLine(2),

  /// Every candidate in a row/col belongs to one region.
  lineClaimingRegion(2),

  /// Every candidate of a region touches a cell, ruling that cell out.
  regionNeighborhood(2),

  /// K regions are confined to K rows (or columns), eliminating others there.
  subsetLines(3);

  const LogicalTechnique(this.tier);

  /// Relative difficulty tier (1 = basic, 2 = intermediate, 3 = advanced).
  final int tier;
}

/// Summary of a logical solve attempt (without backtracking).
class LogicalSolveResult {
  const LogicalSolveResult({
    required this.solved,
    required this.steps,
    required this.maxTechniqueTier,
    required this.placements,
  });

  final bool solved;
  final int steps;
  final int maxTechniqueTier;
  final List<CellCoord> placements;
}

/// Deterministic human-style solver used for difficulty grading and hints.
class LogicalSolver {
  const LogicalSolver._();

  static LogicalSolveResult solve(List<List<int>> regions) {
    final size = regions.length;
    final alive = List<List<bool>>.generate(
      size,
      (_) => List<bool>.filled(size, true),
    );
    final placed = List<bool>.filled(size, false); // row placed
    final colPlaced = List<bool>.filled(size, false);
    final regionPlaced = List<bool>.filled(size, false);
    final placements = <CellCoord>[];
    var steps = 0;
    var maxTier = 1;

    void place(int r, int c) {
      placed[r] = true;
      colPlaced[c] = true;
      final reg = regions[r][c];
      regionPlaced[reg] = true;
      placements.add(CellCoord(r, c));
      for (var i = 0; i < size; i++) {
        if (i != c) alive[r][i] = false;
        if (i != r) alive[i][c] = false;
      }
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = r + dr;
          final nc = c + dc;
          if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
            alive[nr][nc] = false;
          }
        }
      }
      for (var rr = 0; rr < size; rr++) {
        for (var cc = 0; cc < size; cc++) {
          if (regions[rr][cc] == reg && (rr != r || cc != c)) {
            alive[rr][cc] = false;
          }
        }
      }
    }

    while (placements.length < size) {
      final single = _findSingle(
        regions,
        alive,
        placed,
        colPlaced,
        regionPlaced,
      );
      if (single != null) {
        place(single.row, single.col);
        steps++;
        continue;
      }

      if (_applyPointingLines(regions, alive, regionPlaced)) {
        steps++;
        if (maxTier < 2) maxTier = 2;
        continue;
      }

      if (_applyLineClaiming(regions, alive, placed, colPlaced)) {
        steps++;
        if (maxTier < 2) maxTier = 2;
        continue;
      }

      if (_applyRegionNeighborhood(regions, alive, regionPlaced)) {
        steps++;
        if (maxTier < 2) maxTier = 2;
        continue;
      }

      if (_applySubsetLines(regions, alive, regionPlaced)) {
        steps++;
        if (maxTier < 3) maxTier = 3;
        continue;
      }

      return LogicalSolveResult(
        solved: false,
        steps: steps,
        maxTechniqueTier: maxTier,
        placements: placements,
      );
    }

    return LogicalSolveResult(
      solved: true,
      steps: steps,
      maxTechniqueTier: maxTier,
      placements: placements,
    );
  }

  static CellCoord? _findSingle(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<bool> rowPlaced,
    List<bool> colPlaced,
    List<bool> regionPlaced,
  ) {
    final size = regions.length;
    // Check regions first.
    for (var reg = 0; reg < size; reg++) {
      if (regionPlaced[reg]) continue;
      CellCoord? only;
      var count = 0;
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (regions[r][c] == reg && alive[r][c]) {
            only = CellCoord(r, c);
            count++;
            if (count > 1) break;
          }
        }
        if (count > 1) break;
      }
      if (count == 1) return only;
    }

    // Check rows.
    for (var r = 0; r < size; r++) {
      if (rowPlaced[r]) continue;
      var onlyCol = -1;
      var count = 0;
      for (var c = 0; c < size; c++) {
        if (alive[r][c]) {
          onlyCol = c;
          count++;
          if (count > 1) break;
        }
      }
      if (count == 1) return CellCoord(r, onlyCol);
    }

    // Check columns.
    for (var c = 0; c < size; c++) {
      if (colPlaced[c]) continue;
      var onlyRow = -1;
      var count = 0;
      for (var r = 0; r < size; r++) {
        if (alive[r][c]) {
          onlyRow = r;
          count++;
          if (count > 1) break;
        }
      }
      if (count == 1) return CellCoord(onlyRow, c);
    }
    return null;
  }

  static bool _applyPointingLines(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<bool> regionPlaced,
  ) {
    final size = regions.length;
    var changed = false;
    for (var reg = 0; reg < size; reg++) {
      if (regionPlaced[reg]) continue;
      final rows = <int>{};
      final cols = <int>{};
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (regions[r][c] == reg && alive[r][c]) {
            rows.add(r);
            cols.add(c);
          }
        }
      }
      if (rows.length == 1) {
        final targetRow = rows.first;
        for (var c = 0; c < size; c++) {
          if (regions[targetRow][c] != reg && alive[targetRow][c]) {
            alive[targetRow][c] = false;
            changed = true;
          }
        }
      }
      if (cols.length == 1) {
        final targetCol = cols.first;
        for (var r = 0; r < size; r++) {
          if (regions[r][targetCol] != reg && alive[r][targetCol]) {
            alive[r][targetCol] = false;
            changed = true;
          }
        }
      }
    }
    return changed;
  }

  static bool _applyLineClaiming(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<bool> rowPlaced,
    List<bool> colPlaced,
  ) {
    final size = regions.length;
    var changed = false;
    for (var r = 0; r < size; r++) {
      if (rowPlaced[r]) continue;
      final regs = <int>{};
      for (var c = 0; c < size; c++) {
        if (alive[r][c]) regs.add(regions[r][c]);
      }
      if (regs.length == 1) {
        final targetReg = regs.first;
        for (var rr = 0; rr < size; rr++) {
          if (rr == r) continue;
          for (var cc = 0; cc < size; cc++) {
            if (regions[rr][cc] == targetReg && alive[rr][cc]) {
              alive[rr][cc] = false;
              changed = true;
            }
          }
        }
      }
    }
    for (var c = 0; c < size; c++) {
      if (colPlaced[c]) continue;
      final regs = <int>{};
      for (var r = 0; r < size; r++) {
        if (alive[r][c]) regs.add(regions[r][c]);
      }
      if (regs.length == 1) {
        final targetReg = regs.first;
        for (var rr = 0; rr < size; rr++) {
          for (var cc = 0; cc < size; cc++) {
            if (cc == c) continue;
            if (regions[rr][cc] == targetReg && alive[rr][cc]) {
              alive[rr][cc] = false;
              changed = true;
            }
          }
        }
      }
    }
    return changed;
  }

  static bool _applyRegionNeighborhood(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<bool> regionPlaced,
  ) {
    final size = regions.length;
    var changed = false;
    for (var reg = 0; reg < size; reg++) {
      if (regionPlaced[reg]) continue;
      final candidates = <CellCoord>[];
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (regions[r][c] == reg && alive[r][c]) {
            candidates.add(CellCoord(r, c));
          }
        }
      }
      if (candidates.isEmpty || candidates.length > 5) continue;

      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (!alive[r][c] || regions[r][c] == reg) continue;
          final cell = CellCoord(r, c);
          var attacksAll = true;
          for (final cand in candidates) {
            if (cand.row != r && cand.col != c && !cand.touches(cell)) {
              attacksAll = false;
              break;
            }
          }
          if (attacksAll) {
            alive[r][c] = false;
            changed = true;
          }
        }
      }
    }
    return changed;
  }

  /// Checks pairs and triples of unplaced regions confined to K rows/cols.
  static bool _applySubsetLines(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<bool> regionPlaced,
  ) {
    final size = regions.length;
    final activeRegs = <int>[
      for (var reg = 0; reg < size; reg++)
        if (!regionPlaced[reg]) reg,
    ];
    final regRows = <int, Set<int>>{};
    final regCols = <int, Set<int>>{};
    for (final reg in activeRegs) {
      final rows = <int>{};
      final cols = <int>{};
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (regions[r][c] == reg && alive[r][c]) {
            rows.add(r);
            cols.add(c);
          }
        }
      }
      regRows[reg] = rows;
      regCols[reg] = cols;
    }

    // Check subset sizes 2 and 3.
    for (final k in <int>[2, 3]) {
      if (activeRegs.length < k + 1) continue;
      if (_eliminateSubsets(regions, alive, activeRegs, regRows, k, true)) {
        return true;
      }
      if (_eliminateSubsets(regions, alive, activeRegs, regCols, k, false)) {
        return true;
      }
    }
    return false;
  }

  static bool _eliminateSubsets(
    List<List<int>> regions,
    List<List<bool>> alive,
    List<int> activeRegs,
    Map<int, Set<int>> regLines,
    int k,
    bool byRow,
  ) {
    final size = regions.length;
    final chosen = <int>[];

    bool search(int start, Set<int> unionLines) {
      if (chosen.length == k) {
        if (unionLines.length != k) return false;
        final chosenSet = chosen.toSet();
        var changed = false;
        for (final line in unionLines) {
          for (var other = 0; other < size; other++) {
            final r = byRow ? line : other;
            final c = byRow ? other : line;
            if (!chosenSet.contains(regions[r][c]) && alive[r][c]) {
              alive[r][c] = false;
              changed = true;
            }
          }
        }
        return changed;
      }

      for (var i = start; i <= activeRegs.length - (k - chosen.length); i++) {
        final reg = activeRegs[i];
        final lines = regLines[reg]!;
        if (lines.length > k || lines.isEmpty) continue;
        final nextUnion = <int>{...unionLines, ...lines};
        if (nextUnion.length > k) continue;
        chosen.add(reg);
        if (search(i + 1, nextUnion)) return true;
        chosen.removeLast();
      }
      return false;
    }

    return search(0, <int>{});
  }
}
