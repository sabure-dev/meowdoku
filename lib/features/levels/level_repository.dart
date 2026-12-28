import 'dart:convert';

import 'package:flutter/services.dart';

import '../game/domain/domain.dart';

/// Loads pre-generated verified campaign levels from bundled assets.
class LevelRepository {
  const LevelRepository({
    this.assetPath = 'assets/levels/campaign.json',
  });

  final String assetPath;

  Future<List<Puzzle>> loadCampaign() async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final list = decoded['levels']! as List<Object?>;
    return list
        .map((entry) => Puzzle.fromJson(entry! as Map<String, Object?>))
        .toList(growable: false);
  }
}
