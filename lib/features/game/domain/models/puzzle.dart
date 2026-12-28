import 'cell_coord.dart';
import 'difficulty.dart';

/// Immutable Meowdoku puzzle definition with a unique valid solution.
class Puzzle {
  Puzzle({
    required this.id,
    required this.size,
    required List<List<int>> regions,
    required List<int> solution,
    required this.difficulty,
  }) : assert(size >= 4, 'Board size must be at least 4.'),
       assert(regions.length == size, 'Regions row count must match size.'),
       assert(solution.length == size, 'Solution length must match size.'),
       regions = List<List<int>>.unmodifiable(
         regions.map((row) => List<int>.unmodifiable(row)),
       ),
       solution = List<int>.unmodifiable(solution);

  factory Puzzle.fromJson(Map<String, Object?> json) {
    final size = json['size']! as int;
    final rawRegions = json['regions']! as List<Object?>;
    final regions = rawRegions
        .map(
          (row) => (row! as List<Object?>).map((v) => v! as int).toList(),
        )
        .toList();
    final solution = (json['solution']! as List<Object?>)
        .map((v) => v! as int)
        .toList();
    return Puzzle(
      id: json['id']! as int,
      size: size,
      regions: regions,
      solution: solution,
      difficulty: Difficulty.fromJson(json['difficulty']! as String),
    );
  }

  final int id;
  final int size;

  /// Matrix of region indices `0..size-1`.
  final List<List<int>> regions;

  /// Unique solution where `solution[row] == col`.
  final List<int> solution;

  final Difficulty difficulty;

  int regionAt(int row, int col) => regions[row][col];

  int regionAtCoord(CellCoord coord) => regions[coord.row][coord.col];

  bool isInBounds(int row, int col) {
    return row >= 0 && row < size && col >= 0 && col < size;
  }

  bool isSolutionCell(int row, int col) => solution[row] == col;

  List<CellCoord> cellsInRegion(int regionId) {
    final result = <CellCoord>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (regions[r][c] == regionId) {
          result.add(CellCoord(r, c));
        }
      }
    }
    return result;
  }

  List<CellCoord> get solutionCoords => <CellCoord>[
    for (var r = 0; r < size; r++) CellCoord(r, solution[r]),
  ];

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'size': size,
    'difficulty': difficulty.toJson(),
    'regions': regions.map((row) => row.toList()).toList(),
    'solution': solution.toList(),
  };

  /// Compact ASCII rendering for tests and CLI inspection.
  String toAscii({bool showSolution = false}) {
    final buffer = StringBuffer();
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final region = regions[r][c];
        final isPet = showSolution && solution[r] == c;
        final token = isPet ? '[$region]' : ' $region ';
        buffer.write(token);
      }
      if (r < size - 1) buffer.writeln();
    }
    return buffer.toString();
  }
}
