import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:meowdoku/features/game/domain/domain.dart';

/// Generates and verifies the starter campaign level pack.
///
/// Usage: `dart run tool/generate_levels.dart`
void main() {
  const totalLevels = 60;
  const outputPath = 'assets/levels/campaign.json';

  final generator = PuzzleGenerator(random: Random(20261228));
  final puzzles = <Puzzle>[];
  final difficultyCounts = <Difficulty, int>{};
  final sizeCounts = <int, int>{};
  final sw = Stopwatch()..start();

  stdout.writeln('Generating $totalLevels verified Meowdoku levels...');

  for (var level = 1; level <= totalLevels; level++) {
    final size = PuzzleGenerator.boardSizeForLevel(level);
    final levelSw = Stopwatch()..start();
    final puzzle = generator.generate(
      id: level,
      size: size,
      allowSingleCell: false,
      requireLogical: true,
    );
    levelSw.stop();

    // Defensive verification of every generated level.
    if (!PuzzleRules.areRegionsConnected(puzzle.regions)) {
      throw StateError('Level $level failed connectedness check.');
    }
    if (!PuzzleSolver.hasUniqueSolution(puzzle.regions)) {
      throw StateError('Level $level failed uniqueness check.');
    }
    if (!PuzzleRules.isSolved(puzzle, puzzle.solutionCoords)) {
      throw StateError('Level $level failed solution validation.');
    }

    puzzles.add(puzzle);
    difficultyCounts[puzzle.difficulty] =
        (difficultyCounts[puzzle.difficulty] ?? 0) + 1;
    sizeCounts[size] = (sizeCounts[size] ?? 0) + 1;

    if (level <= 3 || level % 10 == 0 || level == totalLevels) {
      stdout.writeln(
        '  Level $level ($size×$size, ${puzzle.difficulty.name}) '
        'in ${levelSw.elapsedMilliseconds}ms',
      );
    }
  }

  sw.stop();

  final payload = <String, Object?>{
    'version': 1,
    'count': puzzles.length,
    'levels': puzzles.map((p) => p.toJson()).toList(),
  };
  final encoded = const JsonEncoder.withIndent('  ').convert(payload);
  File(outputPath).writeAsStringSync('$encoded\n');

  stdout.writeln('\nDone in ${sw.elapsedMilliseconds}ms -> $outputPath');
  stdout.writeln('Sizes: $sizeCounts');
  stdout.writeln('Difficulties: $difficultyCounts');
  stdout.writeln('\nSample Level 1 (5×5):');
  stdout.writeln(puzzles.first.toAscii(showSolution: true));
  stdout.writeln('\nSample Level $totalLevels (9×9):');
  stdout.writeln(puzzles.last.toAscii(showSolution: true));
}
