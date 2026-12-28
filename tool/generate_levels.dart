import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:meowdoku/features/game/domain/domain.dart';

/// Generates and verifies the 1,000-level campaign pack in compact JSON.
///
/// Usage: `dart run tool/generate_levels.dart`
void main() {
  const totalLevels = 1100;
  const outputPath = 'assets/levels/campaign.json';

  final generator = PuzzleGenerator(random: Random(20261228));
  final puzzles = <Puzzle>[];
  final difficultyCounts = <Difficulty, int>{};
  final sizeCounts = <int, int>{};
  final sw = Stopwatch()..start();

  stdout.writeln('Generating $totalLevels verified Meowdoku levels...');

  for (var level = 1; level <= totalLevels; level++) {
    final size = _sizeForCampaignLevel(level);
    final puzzle = generator.generate(
      id: level,
      size: size,
      allowSingleCell: false,
      requireLogical: true,
    );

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

    if (level == 1 || level % 200 == 0 || level == totalLevels) {
      stdout.writeln(
        '  Level $level/$totalLevels ($size×$size, ${puzzle.difficulty.name})',
      );
    }
  }

  sw.stop();

  final payload = <String, Object?>{
    'version': 2,
    'count': puzzles.length,
    'levels': puzzles.map((p) => p.toJson()).toList(growable: false),
  };
  final encoded = jsonEncode(payload);
  File(outputPath).writeAsStringSync(encoded);

  final sizeKb = (File(outputPath).lengthSync() / 1024).toStringAsFixed(1);
  stdout.writeln(
    '\nDone in ${sw.elapsedMilliseconds}ms -> $outputPath ($sizeKb KB)',
  );
  stdout.writeln('Sizes: $sizeCounts');
  stdout.writeln('Difficulties: $difficultyCounts');
}

/// Progressive size curve across 1,100 levels (1..1000 unchanged, 1001..1100 = 10x10).
int _sizeForCampaignLevel(int level) {
  if (level <= 15) return 5;
  if (level <= 50) return 6;
  if (level <= 150) return 7;
  if (level <= 400) return 8;
  if (level <= 1000) return 9;
  return 10;
}
