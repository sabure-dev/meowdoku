import 'dart:convert';

import 'package:flutter/services.dart';

import '../game/domain/domain.dart';

/// Loads bundled verified unique 2-Star Battle puzzles.
class StarBattleRepository {
  const StarBattleRepository();

  Future<List<StarBattlePuzzle>> loadPack() async {
    final raw = await rootBundle.loadString('assets/levels/star_battle.json');
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final list = decoded['levels']! as List<Object?>;
    return list
        .map((item) => StarBattlePuzzle.fromJson(item! as Map<String, Object?>))
        .toList(growable: false);
  }
}
