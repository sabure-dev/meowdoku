import 'dart:collection';

import 'models/cell_coord.dart';
import 'models/puzzle.dart';

/// Type of rule violation between two placed pets.
enum ConflictType { row, column, region, adjacent }

/// Pairwise rule conflict between two coordinates.
class RuleConflict {
  const RuleConflict({
    required this.first,
    required this.second,
    required this.type,
  });

  final CellCoord first;
  final CellCoord second;
  final ConflictType type;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is RuleConflict &&
            other.first == first &&
            other.second == second &&
            other.type == type);
  }

  @override
  int get hashCode => Object.hash(first, second, type);
}

/// Pure rule validation and auto-cross computation for Meowdoku.
class PuzzleRules {
  const PuzzleRules._();

  /// Returns all pairwise conflicts among [pets] on [puzzle].
  static List<RuleConflict> findConflicts(
    Puzzle puzzle,
    Iterable<CellCoord> pets,
  ) {
    final list = pets.toList(growable: false);
    final conflicts = <RuleConflict>[];

    for (var i = 0; i < list.length; i++) {
      final a = list[i];
      final regionA = puzzle.regionAtCoord(a);
      for (var j = i + 1; j < list.length; j++) {
        final b = list[j];
        if (a.row == b.row) {
          conflicts.add(
            RuleConflict(first: a, second: b, type: ConflictType.row),
          );
        }
        if (a.col == b.col) {
          conflicts.add(
            RuleConflict(first: a, second: b, type: ConflictType.column),
          );
        }
        if (regionA == puzzle.regionAtCoord(b)) {
          conflicts.add(
            RuleConflict(first: a, second: b, type: ConflictType.region),
          );
        }
        if (a.touches(b)) {
          conflicts.add(
            RuleConflict(first: a, second: b, type: ConflictType.adjacent),
          );
        }
      }
    }
    return conflicts;
  }

  /// Returns true when [pets] forms a complete, conflict-free solution.
  static bool isSolved(Puzzle puzzle, Iterable<CellCoord> pets) {
    final unique = pets.toSet();
    if (unique.length != puzzle.size) return false;
    for (final p in unique) {
      if (!puzzle.isInBounds(p.row, p.col)) return false;
    }
    return findConflicts(puzzle, unique).isEmpty;
  }

  /// Computes every cell automatically ruled out by placing a pet at [pet]:
  /// its row, its column, its 8 neighbors, and the rest of its color region.
  static Set<CellCoord> autoCrossCells(Puzzle puzzle, CellCoord pet) {
    final size = puzzle.size;
    final region = puzzle.regionAtCoord(pet);
    final crossed = <CellCoord>{};

    for (var i = 0; i < size; i++) {
      if (i != pet.col) crossed.add(CellCoord(pet.row, i));
      if (i != pet.row) crossed.add(CellCoord(i, pet.col));
    }

    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final nr = pet.row + dr;
        final nc = pet.col + dc;
        if (puzzle.isInBounds(nr, nc)) {
          crossed.add(CellCoord(nr, nc));
        }
      }
    }

    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (regionsMatch(puzzle.regions, r, c, region) &&
            (r != pet.row || c != pet.col)) {
          crossed.add(CellCoord(r, c));
        }
      }
    }

    return crossed;
  }

  /// Checks whether every region `0..N-1` is non-empty and 4-connected.
  static bool areRegionsConnected(List<List<int>> regions) {
    final size = regions.length;
    if (size == 0) return false;

    final counts = List<int>.filled(size, 0);
    final startRow = List<int>.filled(size, -1);
    final startCol = List<int>.filled(size, -1);

    for (var r = 0; r < size; r++) {
      if (regions[r].length != size) return false;
      for (var c = 0; c < size; c++) {
        final id = regions[r][c];
        if (id < 0 || id >= size) return false;
        counts[id]++;
        if (startRow[id] == -1) {
          startRow[id] = r;
          startCol[id] = c;
        }
      }
    }

    for (var id = 0; id < size; id++) {
      if (counts[id] == 0) return false;
      if (!isSingleRegionConnected(
        regions,
        id,
        startRow[id],
        startCol[id],
        counts[id],
      )) {
        return false;
      }
    }
    return true;
  }

  /// Returns true if a specific [regionId] forms a single 4-connected component.
  static bool isSingleRegionConnected(
    List<List<int>> regions,
    int regionId,
    int startR,
    int startC,
    int expectedCount,
  ) {
    final size = regions.length;
    final visited = List<bool>.filled(size * size, false);
    final queue = Queue<int>();
    final startIdx = startR * size + startC;
    visited[startIdx] = true;
    queue.add(startIdx);
    var seen = 1;

    while (queue.isNotEmpty) {
      final idx = queue.removeFirst();
      final r = idx ~/ size;
      final c = idx % size;
      if (r > 0) {
        final nIdx = idx - size;
        if (!visited[nIdx] && regions[r - 1][c] == regionId) {
          visited[nIdx] = true;
          queue.add(nIdx);
          seen++;
        }
      }
      if (r + 1 < size) {
        final nIdx = idx + size;
        if (!visited[nIdx] && regions[r + 1][c] == regionId) {
          visited[nIdx] = true;
          queue.add(nIdx);
          seen++;
        }
      }
      if (c > 0) {
        final nIdx = idx - 1;
        if (!visited[nIdx] && regions[r][c - 1] == regionId) {
          visited[nIdx] = true;
          queue.add(nIdx);
          seen++;
        }
      }
      if (c + 1 < size) {
        final nIdx = idx + 1;
        if (!visited[nIdx] && regions[r][c + 1] == regionId) {
          visited[nIdx] = true;
          queue.add(nIdx);
          seen++;
        }
      }
    }

    return seen == expectedCount;
  }

  /// Returns true if any region contains only 1 cell.
  static bool hasSingleCellRegion(List<List<int>> regions) {
    final size = regions.length;
    final counts = List<int>.filled(size, 0);
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        counts[regions[r][c]]++;
      }
    }
    return counts.any((count) => count <= 1);
  }

  static bool regionsMatch(
    List<List<int>> regions,
    int row,
    int col,
    int regionId,
  ) => regions[row][col] == regionId;
}
