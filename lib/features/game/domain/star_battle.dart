import 'dart:math';

import 'models/cell_coord.dart';
import 'models/difficulty.dart';

/// A classic 2-Star Battle puzzle: `size x size` grid split into `size`
/// 4-connected regions where EVERY region, row, and column holds EXACTLY
/// [petsPerUnit] (default 2) non-touching pets.
class StarBattlePuzzle {
  const StarBattlePuzzle({
    required this.id,
    required this.size,
    required this.regions,
    required this.solution,
    this.petsPerUnit = 2,
    this.difficulty = Difficulty.hard,
  });

  factory StarBattlePuzzle.fromJson(Map<String, Object?> json) {
    final rawRegions = json['regions']! as List<Object?>;
    final regions = rawRegions
        .map(
          (row) => (row! as List<Object?>)
              .map((cell) => cell! as int)
              .toList(growable: false),
        )
        .toList(growable: false);
    final rawSol = json['solution']! as List<Object?>;
    final solution = rawSol
        .map((pair) {
          final p = pair! as List<Object?>;
          return CellCoord(p[0]! as int, p[1]! as int);
        })
        .toList(growable: false);
    return StarBattlePuzzle(
      id: json['id']! as int,
      size: json['size']! as int,
      regions: regions,
      solution: solution,
      petsPerUnit: json['k'] as int? ?? 2,
      difficulty: Difficulty.values.firstWhere(
        (d) => d.name == (json['difficulty'] as String? ?? 'hard'),
        orElse: () => Difficulty.hard,
      ),
    );
  }

  final int id;
  final int size;
  final int petsPerUnit;
  final List<List<int>> regions;
  final List<CellCoord> solution;
  final Difficulty difficulty;

  bool isInBounds(int row, int col) =>
      row >= 0 && row < size && col >= 0 && col < size;

  int regionAt(int row, int col) => regions[row][col];

  int regionAtCoord(CellCoord coord) => regions[coord.row][coord.col];

  bool isSolutionCell(int row, int col) =>
      solution.contains(CellCoord(row, col));

  List<CellCoord> cellsInRegion(int regionId) {
    final out = <CellCoord>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (regions[r][c] == regionId) out.add(CellCoord(r, c));
      }
    }
    return out;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'size': size,
    'k': petsPerUnit,
    'difficulty': difficulty.name,
    'regions': regions,
    'solution': solution.map((c) => <int>[c.row, c.col]).toList(),
  };
}

/// Pure rule checks and auto-cross computation for Star Battle (`k = 2`).
class StarBattleRules {
  const StarBattleRules._();

  static int countPetsInRow(Set<CellCoord> pets, int row) =>
      pets.where((p) => p.row == row).length;

  static int countPetsInCol(Set<CellCoord> pets, int col) =>
      pets.where((p) => p.col == col).length;

  static int countPetsInRegion(
    StarBattlePuzzle puzzle,
    Set<CellCoord> pets,
    int regionId,
  ) => pets.where((p) => puzzle.regionAtCoord(p) == regionId).length;

  /// Returns all cells guaranteed blocked after placing [pet] in the context
  /// of the full [allPets] set (neighbors always; full row/col/region only
  /// once that unit reaches [puzzle.petsPerUnit]).
  static Set<CellCoord> autoCrossCells(
    StarBattlePuzzle puzzle,
    Set<CellCoord> allPets,
  ) {
    final blocked = <CellCoord>{};
    final k = puzzle.petsPerUnit;
    final size = puzzle.size;
    final rowCount = List<int>.filled(size, 0);
    final colCount = List<int>.filled(size, 0);
    final regCount = List<int>.filled(size, 0);

    for (final p in allPets) {
      rowCount[p.row]++;
      colCount[p.col]++;
      regCount[puzzle.regionAtCoord(p)]++;
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = p.row + dr;
          final nc = p.col + dc;
          if (puzzle.isInBounds(nr, nc)) blocked.add(CellCoord(nr, nc));
        }
      }
    }

    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final coord = CellCoord(r, c);
        if (allPets.contains(coord)) continue;
        if (rowCount[r] >= k ||
            colCount[c] >= k ||
            regCount[puzzle.regionAt(r, c)] >= k) {
          blocked.add(coord);
        }
      }
    }
    return blocked;
  }

  /// True when every row, column, and region contains exactly `k` pets and
  /// no two pets touch orthogonally or diagonally.
  static bool isSolved(StarBattlePuzzle puzzle, Set<CellCoord> pets) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;
    if (pets.length != size * k) return false;

    final rowCount = List<int>.filled(size, 0);
    final colCount = List<int>.filled(size, 0);
    final regCount = List<int>.filled(size, 0);
    final list = pets.toList(growable: false);

    for (var i = 0; i < list.length; i++) {
      final a = list[i];
      if (!puzzle.isInBounds(a.row, a.col)) return false;
      rowCount[a.row]++;
      colCount[a.col]++;
      regCount[puzzle.regionAtCoord(a)]++;
      for (var j = i + 1; j < list.length; j++) {
        if (a.touches(list[j])) return false;
      }
    }

    for (var i = 0; i < size; i++) {
      if (rowCount[i] != k || colCount[i] != k || regCount[i] != k) {
        return false;
      }
    }
    return true;
  }
}

/// Fast backtracking solver counting solutions up to [limit] for uniqueness.
class StarBattleSolver {
  const StarBattleSolver._();

  static List<List<CellCoord>> solve(
    List<List<int>> regions, {
    int petsPerUnit = 2,
    int limit = 2,
    int maxNodes = 250000,
  }) {
    final size = regions.length;
    final solutions = <List<CellCoord>>[];
    final rowCount = List<int>.filled(size, 0);
    final colCount = List<int>.filled(size, 0);
    final regCount = List<int>.filled(size, 0);
    final adjBlocked = List<List<int>>.generate(
      size,
      (_) => List<int>.filled(size, 0),
    );
    final placed = List<List<bool>>.generate(
      size,
      (_) => List<bool>.filled(size, false),
    );
    final current = <CellCoord>[];
    final targetTotal = size * petsPerUnit;
    var nodes = 0;

    final regionCells = List<List<CellCoord>>.generate(
      size,
      (_) => <CellCoord>[],
    );
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        regionCells[regions[r][c]].add(CellCoord(r, c));
      }
    }

    bool canPlace(int r, int c) {
      if (placed[r][c] || adjBlocked[r][c] > 0) return false;
      if (rowCount[r] >= petsPerUnit || colCount[c] >= petsPerUnit) {
        return false;
      }
      if (regCount[regions[r][c]] >= petsPerUnit) return false;
      return true;
    }

    void toggle(int r, int c, int delta) {
      placed[r][c] = delta > 0;
      rowCount[r] += delta;
      colCount[c] += delta;
      regCount[regions[r][c]] += delta;
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dr == 0 && dc == 0) continue;
          final nr = r + dr;
          final nc = c + dc;
          if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
            adjBlocked[nr][nc] += delta;
          }
        }
      }
    }

    // Simple forward check: every unfinished row/col/region must have enough
    // non-blocked open cells to meet its remaining quota.
    bool feasible() {
      for (var r = 0; r < size; r++) {
        final need = petsPerUnit - rowCount[r];
        if (need <= 0) continue;
        var avail = 0;
        for (var c = 0; c < size; c++) {
          if (canPlace(r, c)) {
            avail++;
            if (avail >= need) break;
          }
        }
        if (avail < need) return false;
      }
      for (var c = 0; c < size; c++) {
        final need = petsPerUnit - colCount[c];
        if (need <= 0) continue;
        var avail = 0;
        for (var r = 0; r < size; r++) {
          if (canPlace(r, c)) {
            avail++;
            if (avail >= need) break;
          }
        }
        if (avail < need) return false;
      }
      for (var reg = 0; reg < size; reg++) {
        final need = petsPerUnit - regCount[reg];
        if (need <= 0) continue;
        var avail = 0;
        for (final cell in regionCells[reg]) {
          if (canPlace(cell.row, cell.col)) {
            avail++;
            if (avail >= need) break;
          }
        }
        if (avail < need) return false;
      }
      return true;
    }

    void search() {
      if (solutions.length >= limit || ++nodes > maxNodes) return;
      if (current.length == targetTotal) {
        solutions.add(List<CellCoord>.from(current));
        return;
      }

      // MRV: pick the unfinished row, col, or region with fewest candidates.
      List<CellCoord>? bestCands;
      var bestSlack = 99999;

      void consider(List<CellCoord> cands, int need) {
        final slack = cands.length - need;
        if (slack < bestSlack) {
          bestSlack = slack;
          bestCands = cands;
        }
      }

      for (var r = 0; r < size; r++) {
        final need = petsPerUnit - rowCount[r];
        if (need <= 0) continue;
        final cands = <CellCoord>[
          for (var c = 0; c < size; c++)
            if (canPlace(r, c)) CellCoord(r, c),
        ];
        if (cands.length < need) return;
        consider(cands, need);
        if (bestSlack == 0) break;
      }

      if (bestSlack > 0) {
        for (var c = 0; c < size; c++) {
          final need = petsPerUnit - colCount[c];
          if (need <= 0) continue;
          final cands = <CellCoord>[
            for (var r = 0; r < size; r++)
              if (canPlace(r, c)) CellCoord(r, c),
          ];
          if (cands.length < need) return;
          consider(cands, need);
          if (bestSlack == 0) break;
        }
      }

      if (bestSlack > 0) {
        for (var reg = 0; reg < size; reg++) {
          final need = petsPerUnit - regCount[reg];
          if (need <= 0) continue;
          final cands = <CellCoord>[
            for (final cell in regionCells[reg])
              if (canPlace(cell.row, cell.col)) cell,
          ];
          if (cands.length < need) return;
          consider(cands, need);
          if (bestSlack == 0) break;
        }
      }

      final cands = bestCands;
      if (cands == null || cands.isEmpty) return;

      // Exact unit fill: place all candidates immediately when slack == 0!
      if (bestSlack == 0) {
        final added = <CellCoord>[];
        for (final cell in cands) {
          if (!canPlace(cell.row, cell.col)) {
            for (final prev in added.reversed) {
              toggle(prev.row, prev.col, -1);
              current.removeLast();
            }
            return;
          }
          toggle(cell.row, cell.col, 1);
          current.add(cell);
          added.add(cell);
        }
        if (feasible()) search();
        for (final prev in added.reversed) {
          toggle(prev.row, prev.col, -1);
          current.removeLast();
        }
        return;
      }

      // Branch on the first candidate cell: either place a pet or forbid it.
      final pick = cands.first;
      toggle(pick.row, pick.col, 1);
      current.add(pick);
      if (feasible()) search();
      current.removeLast();
      toggle(pick.row, pick.col, -1);

      if (solutions.length >= limit || nodes > maxNodes) return;

      // Forbid pick temporarily using adjBlocked.
      adjBlocked[pick.row][pick.col]++;
      if (feasible()) search();
      adjBlocked[pick.row][pick.col]--;
    }

    search();
    return solutions;
  }

  static bool hasUniqueSolution(
    List<List<int>> regions, {
    int petsPerUnit = 2,
    int maxNodes = 250000,
  }) =>
      solve(regions, petsPerUnit: petsPerUnit, limit: 2, maxNodes: maxNodes)
          .length ==
      1;
}

/// Generates verified unique 2-Star Battle puzzles with connected balanced
/// regions via randomized placement + BFS growth + uniqueness repair loop.
class StarBattleGenerator {
  StarBattleGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  static const List<List<int>> _dirs = <List<int>>[
    <int>[-1, 0],
    <int>[1, 0],
    <int>[0, -1],
    <int>[0, 1],
  ];

  StarBattlePuzzle generate({
    required int id,
    int size = 8,
    int petsPerUnit = 2,
    int maxAttempts = 80,
  }) {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final stars = _randomPlacement(size, petsPerUnit);
      if (stars == null) continue;
      final regions = _growConnectedRegions(size, stars, petsPerUnit);
      if (regions == null) continue;

      final repaired = _repairUniqueness(regions, stars, petsPerUnit);
      if (repaired != null) {
        final diff = size <= 8
            ? Difficulty.medium
            : (size == 9 ? Difficulty.hard : Difficulty.expert);
        return StarBattlePuzzle(
          id: id,
          size: size,
          petsPerUnit: petsPerUnit,
          regions: repaired,
          solution: stars,
          difficulty: diff,
        );
      }
    }
    throw StateError(
      'Failed to generate unique Star Battle puzzle (size=$size, k=$petsPerUnit)',
    );
  }

  List<CellCoord>? _randomPlacement(int size, int k) {
    final rowCount = List<int>.filled(size, 0);
    final colCount = List<int>.filled(size, 0);
    final adj = List<List<int>>.generate(size, (_) => List<int>.filled(size, 0));
    final chosen = <CellCoord>[];

    bool placeRow(int r, int startCol, int needInRow) {
      if (needInRow == 0) {
        if (r + 1 == size) return true;
        return placeRow(r + 1, 0, k);
      }
      final cols = <int>[
        for (var c = startCol; c < size; c++)
          if (colCount[c] < k && adj[r][c] == 0) c,
      ]..shuffle(_rng);

      for (final c in cols) {
        // Need enough remaining columns in this row to place needInRow - 1.
        if (size - c - 1 < (needInRow - 1) * 2 - 1 && needInRow > 1) {
          continue;
        }
        chosen.add(CellCoord(r, c));
        rowCount[r]++;
        colCount[c]++;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
              adj[nr][nc]++;
            }
          }
        }
        if (placeRow(r, c + 2, needInRow - 1)) return true;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
              adj[nr][nc]--;
            }
          }
        }
        colCount[c]--;
        rowCount[r]--;
        chosen.removeLast();
      }
      return false;
    }

    return placeRow(0, 0, k) ? chosen : null;
  }

  List<List<int>>? _growConnectedRegions(
    int size,
    List<CellCoord> stars,
    int k,
  ) {
    final grid = List<List<int>>.generate(
      size,
      (_) => List<int>.filled(size, -1),
    );
    final shuffled = List<CellCoord>.from(stars)..shuffle(_rng);

    // Pair nearby stars into `size` regions of `k` stars each, then connect
    // each pair using a shortest BFS path of unassigned cells!
    final groups = List<List<CellCoord>>.generate(size, (_) => <CellCoord>[]);
    final remaining = List<CellCoord>.from(shuffled);

    for (var reg = 0; reg < size; reg++) {
      if (remaining.isEmpty) return null;
      final seed = remaining.removeAt(0);
      groups[reg].add(seed);
      grid[seed.row][seed.col] = reg;

      for (var extra = 1; extra < k; extra++) {
        // Pick the closest unassigned star to `seed` so regions stay compact.
        remaining.sort((a, b) {
          final da = (a.row - seed.row).abs() + (a.col - seed.col).abs();
          final db = (b.row - seed.row).abs() + (b.col - seed.col).abs();
          return da.compareTo(db);
        });
        final partner = remaining.removeAt(0);
        groups[reg].add(partner);
        grid[partner.row][partner.col] = reg;

        final connected = _connectCells(grid, size, seed, partner, reg);
        if (!connected) return null;
      }
    }

    // Flood-fill remaining empty cells from existing region frontiers.
    final frontiers = List<List<CellCoord>>.generate(size, (reg) {
      final list = <CellCoord>[];
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (grid[r][c] == reg) list.add(CellCoord(r, c));
        }
      }
      return list;
    });

    var assigned = 0;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] >= 0) assigned++;
      }
    }
    final total = size * size;
    var guard = 0;
    while (assigned < total && guard++ < total * 8) {
      final candidates = <int>[
        for (var reg = 0; reg < size; reg++)
          if (frontiers[reg].isNotEmpty) reg,
      ];
      if (candidates.isEmpty) return null;
      final reg = candidates[_rng.nextInt(candidates.length)];
      final cellIdx = _rng.nextInt(frontiers[reg].length);
      final base = frontiers[reg][cellIdx];
      final neighbors = <CellCoord>[];
      for (final d in _dirs) {
        final nr = base.row + d[0];
        final nc = base.col + d[1];
        if (nr >= 0 && nr < size && nc >= 0 && nc < size && grid[nr][nc] == -1) {
          neighbors.add(CellCoord(nr, nc));
        }
      }
      if (neighbors.isEmpty) {
        frontiers[reg].removeAt(cellIdx);
        continue;
      }
      final next = neighbors[_rng.nextInt(neighbors.length)];
      grid[next.row][next.col] = reg;
      frontiers[reg].add(next);
      assigned++;
    }
    return assigned == total ? grid : null;
  }

  bool _connectCells(
    List<List<int>> grid,
    int size,
    CellCoord start,
    CellCoord goal,
    int reg,
  ) {
    final prev = List<List<CellCoord?>>.generate(
      size,
      (_) => List<CellCoord?>.filled(size, null),
    );
    final visited = List<List<bool>>.generate(
      size,
      (_) => List<bool>.filled(size, false),
    );
    final queue = <CellCoord>[start];
    visited[start.row][start.col] = true;

    while (queue.isNotEmpty) {
      final cur = queue.removeAt(0);
      if (cur == goal) break;
      final dirs = List<List<int>>.from(_dirs)..shuffle(_rng);
      for (final d in dirs) {
        final nr = cur.row + d[0];
        final nc = cur.col + d[1];
        if (nr < 0 || nr >= size || nc < 0 || nc >= size) continue;
        if (visited[nr][nc]) continue;
        final val = grid[nr][nc];
        if (val != -1 && val != reg) continue;
        visited[nr][nc] = true;
        prev[nr][nc] = cur;
        queue.add(CellCoord(nr, nc));
      }
    }

    if (!visited[goal.row][goal.col]) return false;
    CellCoord? step = goal;
    while (step != null && step != start) {
      grid[step.row][step.col] = reg;
      step = prev[step.row][step.col];
    }
    return true;
  }

  List<List<int>>? _repairUniqueness(
    List<List<int>> initial,
    List<CellCoord> trueStars,
    int k,
  ) {
    final size = initial.length;
    final starSet = trueStars.toSet();
    final regions = initial.map((r) => List<int>.from(r)).toList();

    for (var step = 0; step < 36; step++) {
      final sols = StarBattleSolver.solve(
        regions,
        petsPerUnit: k,
        limit: 2,
        maxNodes: 80000,
      );
      if (sols.length == 1) {
        // Confirm uniqueness with generous node budget.
        if (StarBattleSolver.hasUniqueSolution(
          regions,
          petsPerUnit: k,
          maxNodes: 350000,
        )) {
          return regions;
        }
        return null;
      }
      if (sols.isEmpty) return null;

      // Pick the solution that differs from trueStars.
      final alt = sols.firstWhere(
        (s) => !s.every(starSet.contains),
        orElse: () => sols.last,
      );
      final altOnly = alt.where((c) => !starSet.contains(c)).toList()
        ..shuffle(_rng);
      if (altOnly.isEmpty) return null;

      var mutated = false;
      for (final cell in altOnly) {
        final curReg = regions[cell.row][cell.col];
        final neighborRegs = <int>{};
        for (final d in _dirs) {
          final nr = cell.row + d[0];
          final nc = cell.col + d[1];
          if (nr >= 0 && nr < size && nc >= 0 && nc < size) {
            final nrReg = regions[nr][nc];
            if (nrReg != curReg) neighborRegs.add(nrReg);
          }
        }
        for (final newReg in neighborRegs.toList()..shuffle(_rng)) {
          regions[cell.row][cell.col] = newReg;
          if (_isRegionConnected(regions, curReg)) {
            mutated = true;
            break;
          }
          regions[cell.row][cell.col] = curReg;
        }
        if (mutated) break;
      }
      if (!mutated) return null;
    }
    return null;
  }

  bool _isRegionConnected(List<List<int>> regions, int reg) {
    final size = regions.length;
    CellCoord? start;
    var count = 0;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (regions[r][c] == reg) {
          start ??= CellCoord(r, c);
          count++;
        }
      }
    }
    if (start == null || count == 0) return false;
    final seen = <CellCoord>{start};
    final q = <CellCoord>[start];
    while (q.isNotEmpty) {
      final cur = q.removeAt(0);
      for (final d in _dirs) {
        final nr = cur.row + d[0];
        final nc = cur.col + d[1];
        if (nr < 0 || nr >= size || nc < 0 || nc >= size) continue;
        final next = CellCoord(nr, nc);
        if (regions[nr][nc] == reg && seen.add(next)) q.add(next);
      }
    }
    return seen.length == count;
  }
}

/// Genuine logical hint engine for 2-Star Battle puzzles (never guesses!).
/// Uses real human techniques:
/// 1. Dead-end detection for mistaken manual X marks (using non-touching capacity)
/// 2. Naked fills (open cells == remaining quota)
/// 3. Pointing lines (region saturated in 1 row/col)
/// 4. Line claiming (row/col saturated in 1 region)
/// 5. Subset bands (2 or 3 regions confined to 2 or 3 rows/cols)
/// 6. Exact non-touching capacity contradiction (e.g. a 2x2 block holds at most 1)
/// 7. Safe advancement through already-crossed verified deductions
class StarBattleHintEngine {
  const StarBattleHintEngine._();

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? nextHint({
    required StarBattlePuzzle puzzle,
    required Set<CellCoord> placedPets,
    Set<CellCoord> crossedCells = const <CellCoord>{},
  }) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;
    if (placedPets.length >= size * k) return null;

    final alive = List<List<bool>>.generate(
      size,
      (r) => List<bool>.generate(size, (c) => true),
    );
    final autoBlocked = StarBattleRules.autoCrossCells(puzzle, placedPets);
    for (final p in placedPets) {
      alive[p.row][p.col] = false;
    }
    for (final b in autoBlocked) {
      alive[b.row][b.col] = false;
    }

    // 1. Check whether player's manual X marks broke capacity in any unit.
    final userAlive = alive
        .map((row) => List<bool>.from(row))
        .toList(growable: false);
    for (final x in crossedCells) {
      if (puzzle.isInBounds(x.row, x.col)) userAlive[x.row][x.col] = false;
    }
    final wrongCross = _detectBrokenCapacity(puzzle, placedPets, userAlive, crossedCells);
    if (wrongCross != null) return wrongCross;

    // 2. Run genuine forward logical propagation strictly from placedPets,
    // advancing through already-crossed verified deductions.
    for (var iter = 0; iter < size * size + 1; iter++) {
      final fill = _findNakedFill(puzzle, placedPets, alive);
      if (fill != null) return fill;

      final step = _findEliminationStep(
        puzzle,
        placedPets,
        alive,
        crossedCells,
      );
      if (step != null) return step;

      final verified = _findEliminationStep(
        puzzle,
        placedPets,
        alive,
        const <CellCoord>{},
      );
      if (verified == null) break;
      if (!alive[verified.target.row][verified.target.col]) break;
      alive[verified.target.row][verified.target.col] = false;
    }

    // 3. Only if all single-step techniques are exhausted on an expert 10x10.
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _detectBrokenCapacity(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> userAlive,
    Set<CellCoord> crossedCells,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;
    final wrongManual = crossedCells
        .where(
          (c) =>
              puzzle.isInBounds(c.row, c.col) &&
              puzzle.isSolutionCell(c.row, c.col),
        )
        .toList(growable: false);
    if (wrongManual.isEmpty) return null;

    for (var reg = 0; reg < size; reg++) {
      final need = k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg);
      if (need <= 0) continue;
      final open = _regionOpen(puzzle, userAlive, reg);
      if (!_hasCapacity(open, need)) {
        final culprit = wrongManual.firstWhere(
          (c) => puzzle.regionAtCoord(c) == reg,
          orElse: () => wrongManual.first,
        );
        return (
          target: culprit,
          isPlacePet: false,
          isWrongCross: true,
          messageRu:
              'В выделенном цвете не помещаются оставшиеся $need питомца — уберите лишний X.',
          evidence: puzzle.cellsInRegion(reg).toSet(),
        );
      }
    }
    for (var r = 0; r < size; r++) {
      final need = k - StarBattleRules.countPetsInRow(placedPets, r);
      if (need <= 0) continue;
      final open = _rowOpen(userAlive, r);
      if (!_hasCapacity(open, need)) {
        final culprit = wrongManual.firstWhere(
          (c) => c.row == r,
          orElse: () => wrongManual.first,
        );
        return (
          target: culprit,
          isPlacePet: false,
          isWrongCross: true,
          messageRu:
              'В строке ${r + 1} не помещаются оставшиеся $need питомца — уберите лишний X.',
          evidence: <CellCoord>{
            for (var c = 0; c < size; c++) CellCoord(r, c),
          },
        );
      }
    }
    for (var c = 0; c < size; c++) {
      final need = k - StarBattleRules.countPetsInCol(placedPets, c);
      if (need <= 0) continue;
      final open = _colOpen(userAlive, c);
      if (!_hasCapacity(open, need)) {
        final culprit = wrongManual.firstWhere(
          (x) => x.col == c,
          orElse: () => wrongManual.first,
        );
        return (
          target: culprit,
          isPlacePet: false,
          isWrongCross: true,
          messageRu:
              'В столбце ${c + 1} не помещаются оставшиеся $need питомца — уберите лишний X.',
          evidence: <CellCoord>{
            for (var r = 0; r < size; r++) CellCoord(r, c),
          },
        );
      }
    }
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findNakedFill(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;

    for (var reg = 0; reg < size; reg++) {
      final need = k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg);
      if (need <= 0) continue;
      final open = _regionOpen(puzzle, alive, reg);
      if (open.length == need) {
        return (
          target: open.first,
          isPlacePet: true,
          isWrongCross: false,
          messageRu:
              'В выделенном цвете осталось ровно $need свободн. клетки под $need питомца — ставьте сюда!',
          evidence: puzzle.cellsInRegion(reg).toSet(),
        );
      }
    }
    for (var r = 0; r < size; r++) {
      final need = k - StarBattleRules.countPetsInRow(placedPets, r);
      if (need <= 0) continue;
      final open = _rowOpen(alive, r);
      if (open.length == need) {
        return (
          target: open.first,
          isPlacePet: true,
          isWrongCross: false,
          messageRu:
              'В строке ${r + 1} осталось ровно $need клетки под $need питомца — ставьте сюда!',
          evidence: <CellCoord>{
            for (var c = 0; c < size; c++) CellCoord(r, c),
          },
        );
      }
    }
    for (var c = 0; c < size; c++) {
      final need = k - StarBattleRules.countPetsInCol(placedPets, c);
      if (need <= 0) continue;
      final open = _colOpen(alive, c);
      if (open.length == need) {
        return (
          target: open.first,
          isPlacePet: true,
          isWrongCross: false,
          messageRu:
              'В столбце ${c + 1} осталось ровно $need клетки под $need питомца — ставьте сюда!',
          evidence: <CellCoord>{
            for (var r = 0; r < size; r++) CellCoord(r, c),
          },
        );
      }
    }
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findEliminationStep(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
    Set<CellCoord> alreadyCrossed,
  ) {
    return _findPointingLine(puzzle, placedPets, alive, alreadyCrossed) ??
        _findLineClaiming(puzzle, placedPets, alive, alreadyCrossed) ??
        _findSubsetBands(puzzle, placedPets, alive, alreadyCrossed) ??
        _findCapacityContradiction(puzzle, placedPets, alive, alreadyCrossed);
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findPointingLine(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
    Set<CellCoord> alreadyCrossed,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;

    for (var reg = 0; reg < size; reg++) {
      final need = k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg);
      if (need <= 0) continue;
      final open = _regionOpen(puzzle, alive, reg);
      if (open.isEmpty) continue;
      final rows = open.map((e) => e.row).toSet();
      final cols = open.map((e) => e.col).toSet();

      if (rows.length == 1) {
        final r = rows.first;
        final rowNeed = k - StarBattleRules.countPetsInRow(placedPets, r);
        if (need >= rowNeed) {
          for (var c = 0; c < size; c++) {
            final t = CellCoord(r, c);
            if (puzzle.regionAt(r, c) != reg &&
                alive[r][c] &&
                !alreadyCrossed.contains(t)) {
              return (
                target: t,
                isPlacePet: false,
                isWrongCross: false,
                messageRu:
                    'Все клетки выделенного цвета лежат в строке ${r + 1} и полностью заполняют её ($need из $rowNeed) — ставьте X в остальных клетках строки!',
                evidence: open.toSet(),
              );
            }
          }
        }
      }

      if (cols.length == 1) {
        final c = cols.first;
        final colNeed = k - StarBattleRules.countPetsInCol(placedPets, c);
        if (need >= colNeed) {
          for (var r = 0; r < size; r++) {
            final t = CellCoord(r, c);
            if (puzzle.regionAt(r, c) != reg &&
                alive[r][c] &&
                !alreadyCrossed.contains(t)) {
              return (
                target: t,
                isPlacePet: false,
                isWrongCross: false,
                messageRu:
                    'Все клетки выделенного цвета лежат в столбце ${c + 1} и полностью заполняют его ($need из $colNeed) — ставьте X в остальных клетках столбца!',
                evidence: open.toSet(),
              );
            }
          }
        }
      }
    }
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findLineClaiming(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
    Set<CellCoord> alreadyCrossed,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;

    for (var r = 0; r < size; r++) {
      final rowNeed = k - StarBattleRules.countPetsInRow(placedPets, r);
      if (rowNeed <= 0) continue;
      final open = _rowOpen(alive, r);
      final regs = open.map(puzzle.regionAtCoord).toSet();
      if (regs.length == 1) {
        final reg = regs.first;
        final regNeed = k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg);
        if (rowNeed >= regNeed) {
          for (final cell in puzzle.cellsInRegion(reg)) {
            if (cell.row != r &&
                alive[cell.row][cell.col] &&
                !alreadyCrossed.contains(cell)) {
              return (
                target: cell,
                isPlacePet: false,
                isWrongCross: false,
                messageRu:
                    'Все клетки строки ${r + 1} относятся к одному цвету — все оставшиеся питомцы этого цвета точно там, значит здесь X.',
                evidence: open.toSet(),
              );
            }
          }
        }
      }
    }

    for (var c = 0; c < size; c++) {
      final colNeed = k - StarBattleRules.countPetsInCol(placedPets, c);
      if (colNeed <= 0) continue;
      final open = _colOpen(alive, c);
      final regs = open.map(puzzle.regionAtCoord).toSet();
      if (regs.length == 1) {
        final reg = regs.first;
        final regNeed = k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg);
        if (colNeed >= regNeed) {
          for (final cell in puzzle.cellsInRegion(reg)) {
            if (cell.col != c &&
                alive[cell.row][cell.col] &&
                !alreadyCrossed.contains(cell)) {
              return (
                target: cell,
                isPlacePet: false,
                isWrongCross: false,
                messageRu:
                    'Все клетки столбца ${c + 1} относятся к одному цвету — все оставшиеся питомцы этого цвета точно там, значит здесь X.',
                evidence: open.toSet(),
              );
            }
          }
        }
      }
    }
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findSubsetBands(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
    Set<CellCoord> alreadyCrossed,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;
    final activeRegs = <int>[
      for (var reg = 0; reg < size; reg++)
        if (k - StarBattleRules.countPetsInRegion(puzzle, placedPets, reg) == k)
          reg,
    ];

    for (final bandSize in <int>[2, 3]) {
      if (activeRegs.length < bandSize + 1) continue;
      for (final byRow in <bool>[true, false]) {
        final regLines = <int, Set<int>>{
          for (final reg in activeRegs)
            reg: _regionOpen(puzzle, alive, reg)
                .map((e) => byRow ? e.row : e.col)
                .toSet(),
        };
        final chosen = <int>[];
        ({
          CellCoord target,
          bool isPlacePet,
          bool isWrongCross,
          String messageRu,
          Set<CellCoord> evidence,
        })? search(int start, Set<int> unionLines) {
          if (chosen.length == bandSize) {
            if (unionLines.length != bandSize) return null;
            // Verify lines have full remaining quota == bandSize * k.
            final lineQuota = unionLines.fold<int>(
              0,
              (acc, l) =>
                  acc +
                  (k -
                      (byRow
                          ? StarBattleRules.countPetsInRow(placedPets, l)
                          : StarBattleRules.countPetsInCol(placedPets, l))),
            );
            if (lineQuota > bandSize * k) return null;
            final chosenSet = chosen.toSet();
            for (final line in unionLines) {
              for (var other = 0; other < size; other++) {
                final r = byRow ? line : other;
                final c = byRow ? other : line;
                final t = CellCoord(r, c);
                if (!chosenSet.contains(puzzle.regionAt(r, c)) &&
                    alive[r][c] &&
                    !alreadyCrossed.contains(t)) {
                  final list = (unionLines.toList()..sort())
                      .map((i) => '${i + 1}')
                      .join(', ');
                  final ev = <CellCoord>{
                    for (final reg in chosen) ..._regionOpen(puzzle, alive, reg),
                  };
                  return (
                    target: t,
                    isPlacePet: false,
                    isWrongCross: false,
                    messageRu: byRow
                        ? 'Эти $bandSize цвета целиком лежат в строках $list и полностью заполняют их — ставьте X в остальных клетках!'
                        : 'Эти $bandSize цвета целиком лежат в столбцах $list и полностью заполняют их — ставьте X в остальных клетках!',
                    evidence: ev,
                  );
                }
              }
            }
            return null;
          }
          for (var i = start; i <= activeRegs.length - (bandSize - chosen.length); i++) {
            final reg = activeRegs[i];
            final lines = regLines[reg]!;
            if (lines.isEmpty || lines.length > bandSize) continue;
            final next = <int>{...unionLines, ...lines};
            if (next.length > bandSize) continue;
            chosen.add(reg);
            final hit = search(i + 1, next);
            chosen.removeLast();
            if (hit != null) return hit;
          }
          return null;
        }

        final hit = search(0, <int>{});
        if (hit != null) return hit;
      }
    }
    return null;
  }

  static ({
    CellCoord target,
    bool isPlacePet,
    bool isWrongCross,
    String messageRu,
    Set<CellCoord> evidence,
  })? _findCapacityContradiction(
    StarBattlePuzzle puzzle,
    Set<CellCoord> placedPets,
    List<List<bool>> alive,
    Set<CellCoord> alreadyCrossed,
  ) {
    final size = puzzle.size;
    final k = puzzle.petsPerUnit;

    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final target = CellCoord(r, c);
        if (!alive[r][c] ||
            puzzle.isSolutionCell(r, c) ||
            alreadyCrossed.contains(target)) {
          continue;
        }

        final testPets = <CellCoord>{...placedPets, target};
        final testAlive = alive
            .map((row) => List<bool>.from(row))
            .toList(growable: false);
        testAlive[r][c] = false;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = r + dr;
            final nc = c + dc;
            if (puzzle.isInBounds(nr, nc)) testAlive[nr][nc] = false;
          }
        }
        if (StarBattleRules.countPetsInRow(testPets, r) >= k) {
          for (var cc = 0; cc < size; cc++) {
            testAlive[r][cc] = false;
          }
        }
        if (StarBattleRules.countPetsInCol(testPets, c) >= k) {
          for (var rr = 0; rr < size; rr++) {
            testAlive[rr][c] = false;
          }
        }
        final tReg = puzzle.regionAt(r, c);
        if (StarBattleRules.countPetsInRegion(puzzle, testPets, tReg) >= k) {
          for (final x in puzzle.cellsInRegion(tReg)) {
            testAlive[x.row][x.col] = false;
          }
        }

        for (var reg = 0; reg < size; reg++) {
          final need = k - StarBattleRules.countPetsInRegion(puzzle, testPets, reg);
          if (need <= 0) continue;
          final rem = _regionOpen(puzzle, testAlive, reg);
          if (!_hasCapacity(rem, need)) {
            return (
              target: target,
              isPlacePet: false,
              isWrongCross: false,
              messageRu:
                  'Если поставить питомца сюда, в выделенном цвете уже не поместятся $need некасающихся питомца — значит, здесь точно X.',
              evidence: _regionOpen(puzzle, alive, reg).toSet(),
            );
          }
        }
        for (var rr = 0; rr < size; rr++) {
          final need = k - StarBattleRules.countPetsInRow(testPets, rr);
          if (need <= 0) continue;
          final rem = _rowOpen(testAlive, rr);
          if (!_hasCapacity(rem, need)) {
            return (
              target: target,
              isPlacePet: false,
              isWrongCross: false,
              messageRu:
                  'Если поставить питомца сюда, в строке ${rr + 1} не поместятся $need некасающихся питомца — значит, здесь точно X.',
              evidence: _rowOpen(alive, rr).toSet(),
            );
          }
        }
        for (var cc = 0; cc < size; cc++) {
          final need = k - StarBattleRules.countPetsInCol(testPets, cc);
          if (need <= 0) continue;
          final rem = _colOpen(testAlive, cc);
          if (!_hasCapacity(rem, need)) {
            return (
              target: target,
              isPlacePet: false,
              isWrongCross: false,
              messageRu:
                  'Если поставить питомца сюда, в столбце ${cc + 1} не поместятся $need некасающихся питомца — значит, здесь точно X.',
              evidence: _colOpen(alive, cc).toSet(),
            );
          }
        }
      }
    }
    return null;
  }

  /// True iff [cells] contains at least [need] mutually non-touching cells.
  static bool _hasCapacity(List<CellCoord> cells, int need) {
    if (need <= 0) return true;
    if (cells.length < need) return false;
    if (need == 1) return true;
    // Exact check for need == 2 (O(n^2), ultra-fast for small units).
    if (need == 2) {
      for (var i = 0; i < cells.length; i++) {
        for (var j = i + 1; j < cells.length; j++) {
          if (!cells[i].touches(cells[j])) return true;
        }
      }
      return false;
    }
    return true;
  }

  static List<CellCoord> _regionOpen(
    StarBattlePuzzle puzzle,
    List<List<bool>> alive,
    int reg,
  ) {
    final out = <CellCoord>[];
    for (final c in puzzle.cellsInRegion(reg)) {
      if (alive[c.row][c.col]) out.add(c);
    }
    return out;
  }

  static List<CellCoord> _rowOpen(List<List<bool>> alive, int r) => <CellCoord>[
    for (var c = 0; c < alive.length; c++)
      if (alive[r][c]) CellCoord(r, c),
  ];

  static List<CellCoord> _colOpen(List<List<bool>> alive, int c) => <CellCoord>[
    for (var r = 0; r < alive.length; r++)
      if (alive[r][c]) CellCoord(r, c),
  ];
}
