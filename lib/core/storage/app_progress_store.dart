import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persisted snapshot of player settings and campaign progress.
class SavedProgress {
  const SavedProgress({
    this.completedLevels = const <int>{},
    this.bestScores = const <int, int>{},
    this.totalScore = 0,
    this.lastLevelId = 1,
    this.autoCrossEnabled = true,
    this.softMode = false,
    this.showRules = true,
    this.hapticsEnabled = true,
    this.skipHomeToGame = false,
    this.selectedSkinId = 'cat',
  });

  final Set<int> completedLevels;
  final Map<int, int> bestScores;
  final int totalScore;
  final int lastLevelId;
  final bool autoCrossEnabled;
  final bool softMode;
  final bool showRules;
  final bool hapticsEnabled;
  final bool skipHomeToGame;
  final String selectedSkinId;
}

/// Local storage wrapper backed by `shared_preferences`.
class AppProgressStore {
  const AppProgressStore();

  static const String _kCompleted = 'completed_levels';
  static const String _kBestScores = 'best_scores_json';
  static const String _kTotalScore = 'total_score';
  static const String _kLastLevel = 'last_level_id';
  static const String _kAutoCross = 'auto_cross_enabled';
  static const String _kSoftMode = 'soft_mode';
  static const String _kShowRules = 'show_rules';
  static const String _kHaptics = 'haptics_enabled';
  static const String _kSkipHome = 'skip_home_to_game';
  static const String _kSkin = 'selected_skin_id';

  Future<SavedProgress> load() async {
    final prefs = await SharedPreferences.getInstance();
    final completedRaw = prefs.getStringList(_kCompleted) ?? const <String>[];
    final completed = completedRaw
        .map(int.tryParse)
        .whereType<int>()
        .toSet();

    final bestScores = <int, int>{};
    final bestRaw = prefs.getString(_kBestScores);
    if (bestRaw != null && bestRaw.isNotEmpty) {
      final decoded = jsonDecode(bestRaw) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        final key = int.tryParse(entry.key);
        final val = entry.value;
        if (key != null && val is int) {
          bestScores[key] = val;
        }
      }
    }

    return SavedProgress(
      completedLevels: completed,
      bestScores: bestScores,
      totalScore: prefs.getInt(_kTotalScore) ?? 0,
      lastLevelId: prefs.getInt(_kLastLevel) ?? 1,
      autoCrossEnabled: prefs.getBool(_kAutoCross) ?? true,
      softMode: prefs.getBool(_kSoftMode) ?? false,
      showRules: prefs.getBool(_kShowRules) ?? true,
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      skipHomeToGame: prefs.getBool(_kSkipHome) ?? false,
      selectedSkinId: prefs.getString(_kSkin) ?? 'cat',
    );
  }

  Future<void> saveProgress({
    required Set<int> completedLevels,
    required Map<int, int> bestScores,
    required int totalScore,
    required int lastLevelId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompleted,
      completedLevels.map((e) => '$e').toList(growable: false),
    );
    await prefs.setString(
      _kBestScores,
      jsonEncode(<String, int>{
        for (final e in bestScores.entries) '${e.key}': e.value,
      }),
    );
    await prefs.setInt(_kTotalScore, totalScore);
    await prefs.setInt(_kLastLevel, lastLevelId);
  }

  Future<void> saveSettings({
    required bool autoCrossEnabled,
    required bool softMode,
    required bool showRules,
    required bool hapticsEnabled,
    required bool skipHomeToGame,
    required String selectedSkinId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoCross, autoCrossEnabled);
    await prefs.setBool(_kSoftMode, softMode);
    await prefs.setBool(_kShowRules, showRules);
    await prefs.setBool(_kHaptics, hapticsEnabled);
    await prefs.setBool(_kSkipHome, skipHomeToGame);
    await prefs.setString(_kSkin, selectedSkinId);
  }

  Future<void> resetProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCompleted);
    await prefs.remove(_kBestScores);
    await prefs.remove(_kTotalScore);
    await prefs.remove(_kLastLevel);
  }
}
