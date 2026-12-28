import 'logical_solver.dart';
import 'models/difficulty.dart';

/// Fast constraint-propagating backtracking solver for Meowdoku.
class PuzzleSolver {
  const PuzzleSolver._();

  /// Finds up to [limit] valid solutions for the given [regions] grid.
  ///
  /// Each solution is a list `sol` of length `N` where `sol[row] == col`.
  static List<List<int>> findSolutions(
    List<List<int>> regions, {
    int limit = 2,
  }) {
    final size = regions.length;
    final regionCells = List<List<int>>.generate(size, (_) => <int>[]);
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        regionCells[regions[r][c]].add(r * size + c);
      }
    }

    // Region-first ordering with MRV (pick smallest unplaced region next).
    final rowUsed = List<bool>.filled(size, false);
    final colUsed = List<bool>.filled(size, false);
    final regionUsed = List<bool>.filled(size, false);
    final current = List<int>.filled(size, -1);
    final solutions = <List<int>>[];

    bool isSafe(int r, int c) {
      if (rowUsed[r] || colUsed[c]) return false;
      for (var pr = r - 1; pr <= r + 1; pr++) {
        if (pr < 0 || pr >= size) continue;
        final pc = current[pr];
        if (pc != -1 && (pc - c).abs() <= 1) return false;
      }
      return true;
    }

    void search(int placed) {
      if (solutions.length >= limit) return;
      if (placed == size) {
        solutions.add(List<int>.from(current));
        return;
      }

      // Choose unplaced region with fewest currently legal cells (MRV).
      var bestRegion = -1;
      var bestCount = size * size + 1;
      for (var reg = 0; reg < size; reg++) {
        if (regionUsed[reg]) continue;
        var count = 0;
        for (final idx in regionCells[reg]) {
          final r = idx ~/ size;
          final c = idx % size;
          if (isSafe(r, c)) {
            count++;
            if (count >= bestCount) break;
          }
        }
        if (count == 0) return; // dead end
        if (count < bestCount) {
          bestCount = count;
          bestRegion = reg;
          if (bestCount == 1) break;
        }
      }

      regionUsed[bestRegion] = true;
      for (final idx in regionCells[bestRegion]) {
        final r = idx ~/ size;
        final c = idx % size;
        if (!isSafe(r, c)) continue;

        rowUsed[r] = true;
        colUsed[c] = true;
        current[r] = c;

        search(placed + 1);

        current[r] = -1;
        rowUsed[r] = false;
        colUsed[c] = false;
        if (solutions.length >= limit) break;
      }
      regionUsed[bestRegion] = false;
    }

    search(0);
    return solutions;
  }

  /// Returns true if [regions] has exactly one valid solution.
  static bool hasUniqueSolution(List<List<int>> regions) {
    return findSolutions(regions, limit: 2).length == 1;
  }

  /// Grades puzzle difficulty using human-style logical techniques.
  static Difficulty gradeDifficulty(List<List<int>> regions) {
    final result = LogicalSolver.solve(regions);
    final size = regions.length;
    if (!result.solved) return Difficulty.expert;

    final maxTier = result.maxTechniqueTier;
    if (size <= 5 && maxTier <= 2) return Difficulty.easy;
    if (size <= 6 && maxTier <= 1) return Difficulty.easy;
    if (size <= 6 && maxTier <= 2) return Difficulty.medium;
    if (size <= 7 && maxTier <= 2) return Difficulty.medium;
    if (size <= 8 && maxTier <= 2) return Difficulty.hard;
    if (maxTier >= 3) return Difficulty.expert;
    return Difficulty.hard;
  }
}
