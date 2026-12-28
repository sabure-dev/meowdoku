import 'dart:math';

import 'logical_solver.dart';
import 'models/difficulty.dart';
import 'models/puzzle.dart';
import 'rules.dart';
import 'solver.dart';

/// Generates verified Meowdoku puzzles with guaranteed unique solutions.
class PuzzleGenerator {
  PuzzleGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  static const List<List<int>> _dirs = <List<int>>[
    <int>[-1, 0],
    <int>[1, 0],
    <int>[0, -1],
    <int>[0, 1],
  ];

  /// Generates a valid [Puzzle] of size [size] with exactly one solution.
  ///
  /// When [requireLogical] is true, only puzzles solvable by human-style
  /// deductions (no guessing) are accepted.
  Puzzle generate({
    required int id,
    required int size,
    bool allowSingleCell = false,
    bool requireLogical = true,
    int maxAttempts = 600,
    int maxRepairSteps = 40,
  }) {
    assert(size >= 4 && size <= 12, 'Supported board size is 4..12.');

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final solution = _generateRandomSolution(size);
      if (solution == null) continue;

      final regions = _growRegions(size, solution);
      final solved = _repairToUnique(
        regions,
        solution,
        allowSingleCell: allowSingleCell,
        maxSteps: maxRepairSteps,
      );
      if (!solved) continue;

      if (!allowSingleCell && PuzzleRules.hasSingleCellRegion(regions)) {
        continue;
      }

      if (requireLogical && !LogicalSolver.solve(regions).solved) {
        continue;
      }

      final difficulty = PuzzleSolver.gradeDifficulty(regions);
      return Puzzle(
        id: id,
        size: size,
        regions: regions,
        solution: solution,
        difficulty: difficulty,
      );
    }

    throw StateError(
      'Failed to generate unique $size x $size puzzle after $maxAttempts attempts.',
    );
  }

  /// Generates a random non-touching placement (`solution[row] == col`).
  List<int>? _generateRandomSolution(int size) {
    final cols = List<int>.generate(size, (i) => i);
    final colUsed = List<bool>.filled(size, false);
    final solution = List<int>.filled(size, -1);

    bool backtrack(int row) {
      if (row == size) return true;
      cols.shuffle(_rng);
      final candidates = List<int>.from(cols);
      for (final col in candidates) {
        if (colUsed[col]) continue;
        if (row > 0 && (solution[row - 1] - col).abs() <= 1) continue;
        colUsed[col] = true;
        solution[row] = col;
        if (backtrack(row + 1)) return true;
        solution[row] = -1;
        colUsed[col] = false;
      }
      return false;
    }

    return backtrack(0) ? solution : null;
  }

  /// Grows `size` 4-connected regions from the solution cells as seeds.
  List<List<int>> _growRegions(int size, List<int> solution) {
    final regions = List<List<int>>.generate(
      size,
      (_) => List<int>.filled(size, -1),
    );
    final counts = List<int>.filled(size, 1);
    final order = List<int>.generate(size, (i) => i)..shuffle(_rng);

    for (var i = 0; i < size; i++) {
      final row = order[i];
      regions[row][solution[row]] = i;
    }

    var unassigned = size * size - size;
    // Slight cap bias keeps regions visually balanced rather than 1 giant blob.
    final targetAvg = (size * size) / size;

    while (unassigned > 0) {
      // Gather unassigned cells with at least one assigned orthogonal neighbor.
      final candidates = <(int, int, int, double)>[];
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (regions[r][c] != -1) continue;
          final neighborRegs = <int>[];
          for (final d in _dirs) {
            final nr = r + d[0];
            final nc = c + d[1];
            if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
              final reg = regions[nr][nc];
              if (reg != -1) neighborRegs.add(reg);
            }
          }
          if (neighborRegs.isEmpty) continue;
          // Prefer smaller neighboring regions for organic, balanced shapes.
          for (final reg in neighborRegs) {
            final sizeRatio = counts[reg] / targetAvg;
            final weight = 1.0 / (sizeRatio * sizeRatio + 0.25);
            candidates.add((r, c, reg, weight));
          }
        }
      }

      if (candidates.isEmpty) break;
      var totalWeight = 0.0;
      for (final item in candidates) {
        totalWeight += item.$4;
      }
      var pick = _rng.nextDouble() * totalWeight;
      var chosen = candidates.last;
      for (final item in candidates) {
        pick -= item.$4;
        if (pick <= 0) {
          chosen = item;
          break;
        }
      }

      final r = chosen.$1;
      final c = chosen.$2;
      final reg = chosen.$3;
      if (regions[r][c] == -1) {
        regions[r][c] = reg;
        counts[reg]++;
        unassigned--;
      }
    }

    return regions;
  }

  /// Tries to break alternate solutions by reassigning boundary cells.
  bool _repairToUnique(
    List<List<int>> regions,
    List<int> primary, {
    required bool allowSingleCell,
    required int maxSteps,
  }) {
    final size = regions.length;
    final seedRegion = <int, int>{};
    final counts = List<int>.filled(size, 0);
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        counts[regions[r][c]]++;
      }
      seedRegion[r * size + primary[r]] = regions[r][primary[r]];
    }

    for (var step = 0; step < maxSteps; step++) {
      final sols = PuzzleSolver.findSolutions(regions, limit: 2);
      if (sols.length == 1) return true;
      if (sols.isEmpty) return false;

      // Pick the solution that differs from primary.
      final alt = _sameSolution(sols[0], primary) ? sols[1] : sols[0];

      // Collect candidate cells where alt differs from primary to break alt.
      final candidates = <(int, int, int)>[];
      for (var r = 0; r < size; r++) {
        final altCol = alt[r];
        if (altCol == primary[r]) continue;
        final curReg = regions[r][altCol];
        if (!allowSingleCell && counts[curReg] <= 2) continue;
        final neighborRegs = <int>{};
        for (final d in _dirs) {
          final nr = r + d[0];
          final nc = altCol + d[1];
          if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
            final nReg = regions[nr][nc];
            if (nReg != curReg) neighborRegs.add(nReg);
          }
        }
        for (final nReg in neighborRegs) {
          candidates.add((r, altCol, nReg));
        }
      }

      // Fallback: try nudging any non-seed boundary cell.
      if (candidates.isEmpty) {
        for (var r = 0; r < size; r++) {
          for (var c = 0; c < size; c++) {
            if (seedRegion.containsKey(r * size + c)) continue;
            final curReg = regions[r][c];
            if (!allowSingleCell && counts[curReg] <= 2) continue;
            for (final d in _dirs) {
              final nr = r + d[0];
              final nc = c + d[1];
              if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
                final nReg = regions[nr][nc];
                if (nReg != curReg) {
                  candidates.add((r, c, nReg));
                  break;
                }
              }
            }
          }
        }
      }

      candidates.shuffle(_rng);
      var moved = false;
      for (final (r, c, targetReg) in candidates) {
        final oldReg = regions[r][c];
        if (seedRegion.containsKey(r * size + c)) continue;
        if (counts[oldReg] <= (allowSingleCell ? 1 : 2)) continue;

        regions[r][c] = targetReg;
        counts[oldReg]--;
        counts[targetReg]++;

        if (_isRegionStillConnected(regions, oldReg, counts[oldReg])) {
          moved = true;
          break;
        }

        // Revert if move split the old region.
        regions[r][c] = oldReg;
        counts[oldReg]++;
        counts[targetReg]--;
      }

      if (!moved) return false;
    }

    return PuzzleSolver.hasUniqueSolution(regions);
  }

  bool _isRegionStillConnected(
    List<List<int>> regions,
    int regionId,
    int expectedCount,
  ) {
    final size = regions.length;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (regions[r][c] == regionId) {
          return PuzzleRules.isSingleRegionConnected(
            regions,
            regionId,
            r,
            c,
            expectedCount,
          );
        }
      }
    }
    return false;
  }

  bool _sameSolution(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Helper returning the recommended board size for a campaign [level] (1-based).
  static int boardSizeForLevel(int level) {
    if (level <= 6) return 5;
    if (level <= 14) return 6;
    if (level <= 24) return 7;
    if (level <= 40) return 8;
    return 9;
  }

  /// Returns a nice descriptive label for [difficulty].
  static Difficulty difficultyForSizeHint(int size) {
    if (size <= 5) return Difficulty.easy;
    if (size <= 7) return Difficulty.medium;
    if (size <= 8) return Difficulty.hard;
    return Difficulty.expert;
  }
}
