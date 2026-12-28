import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:meowdoku/features/game/domain/domain.dart';

/// Generates a verified pack of unique 2-Star Battle puzzles (`8x8` & `9x9`).
void main() {
  final sw = Stopwatch()..start();
  final gen = StarBattleGenerator(random: Random(20261228));
  final levels = <Map<String, Object?>>[];

  const specs = <(int, int)>[
    (80, 8), // 80 verified 8x8 puzzles (medium)
    (80, 9), // 80 verified 9x9 puzzles (hard)
    (40, 10), // 40 verified 10x10 grandmaster puzzles (expert)
  ];

  var id = 1;
  for (final (count, size) in specs) {
    for (var i = 0; i < count; i++) {
      final p = gen.generate(id: id, size: size, petsPerUnit: 2);
      levels.add(p.toJson());
      id++;
      if (id % 10 == 1) {
        stdout.writeln('Generated ${id - 1} Star Battle puzzles (${sw.elapsedMilliseconds} ms)...');
      }
    }
  }

  final outFile = File('assets/levels/star_battle.json');
  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(
    jsonEncode(<String, Object?>{
      'version': 1,
      'count': levels.length,
      'levels': levels,
    }),
  );
  final kb = outFile.lengthSync() / 1024;
  stdout.writeln(
    'Saved ${levels.length} verified unique 2-Star Battle puzzles to '
    '${outFile.path} (${kb.toStringAsFixed(1)} KB) in ${sw.elapsedMilliseconds} ms!',
  );
}
