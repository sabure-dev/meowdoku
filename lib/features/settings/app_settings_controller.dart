import 'package:flutter/foundation.dart';

import '../../core/pets/pet_skin.dart';
import '../../core/storage/app_progress_store.dart';

/// Holds app-wide settings and persisted campaign progress.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController({
    AppProgressStore? store,
    SavedProgress initial = const SavedProgress(),
  }) : _store = store ?? const AppProgressStore(),
       _completedLevels = Set<int>.from(initial.completedLevels),
       _bestScores = Map<int, int>.from(initial.bestScores),
       _totalScore = initial.totalScore,
       _lastLevelId = initial.lastLevelId,
       _autoCrossEnabled = initial.autoCrossEnabled,
       _softMode = initial.softMode,
       _showRules = initial.showRules,
       _hapticsEnabled = initial.hapticsEnabled,
       _skipHomeToGame = initial.skipHomeToGame,
       _selectedSkinId = initial.selectedSkinId;

  final AppProgressStore _store;

  final Set<int> _completedLevels;
  final Map<int, int> _bestScores;
  int _totalScore;
  int _lastLevelId;
  bool _autoCrossEnabled;
  bool _softMode;
  bool _showRules;
  bool _hapticsEnabled;
  bool _skipHomeToGame;
  String _selectedSkinId;

  Set<int> get completedLevels => Set<int>.unmodifiable(_completedLevels);
  Map<int, int> get bestScores => Map<int, int>.unmodifiable(_bestScores);
  int get totalScore => _totalScore;
  int get lastLevelId => _lastLevelId;
  bool get autoCrossEnabled => _autoCrossEnabled;
  bool get softMode => _softMode;
  bool get showRules => _showRules;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get skipHomeToGame => _skipHomeToGame;
  String get selectedSkinId => _selectedSkinId;
  PetSkin get activeSkin => PetSkins.byId(_selectedSkinId);

  bool isLevelCompleted(int levelId) => _completedLevels.contains(levelId);

  int bestScoreFor(int levelId) => _bestScores[levelId] ?? 0;

  Future<void> loadFromStorage() async {
    final saved = await _store.load();
    _completedLevels
      ..clear()
      ..addAll(saved.completedLevels);
    _bestScores
      ..clear()
      ..addAll(saved.bestScores);
    _totalScore = saved.totalScore;
    _lastLevelId = saved.lastLevelId;
    _autoCrossEnabled = saved.autoCrossEnabled;
    _softMode = saved.softMode;
    _showRules = saved.showRules;
    _hapticsEnabled = saved.hapticsEnabled;
    _skipHomeToGame = saved.skipHomeToGame;
    _selectedSkinId = saved.selectedSkinId;
    notifyListeners();
  }

  Future<void> recordLevelCompleted({
    required int levelId,
    required int levelScore,
    required int nextLevelId,
  }) async {
    _completedLevels.add(levelId);
    final prevBest = _bestScores[levelId] ?? 0;
    if (levelScore > prevBest) {
      _totalScore += levelScore - prevBest;
      _bestScores[levelId] = levelScore;
    }
    _lastLevelId = nextLevelId;
    notifyListeners();
    await _store.saveProgress(
      completedLevels: _completedLevels,
      bestScores: _bestScores,
      totalScore: _totalScore,
      lastLevelId: _lastLevelId,
    );
  }

  Future<void> setLastLevelId(int levelId) async {
    if (_lastLevelId == levelId) return;
    _lastLevelId = levelId;
    notifyListeners();
    await _store.saveProgress(
      completedLevels: _completedLevels,
      bestScores: _bestScores,
      totalScore: _totalScore,
      lastLevelId: _lastLevelId,
    );
  }

  Future<void> setAutoCrossEnabled(bool value) async {
    if (_autoCrossEnabled == value) return;
    _autoCrossEnabled = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setSoftMode(bool value) async {
    if (_softMode == value) return;
    _softMode = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setShowRules(bool value) async {
    if (_showRules == value) return;
    _showRules = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setSkipHomeToGame(bool value) async {
    if (_skipHomeToGame == value) return;
    _skipHomeToGame = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setSelectedSkinId(String skinId) async {
    if (_selectedSkinId == skinId) return;
    _selectedSkinId = skinId;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> resetProgress() async {
    _completedLevels.clear();
    _bestScores.clear();
    _totalScore = 0;
    _lastLevelId = 1;
    notifyListeners();
    await _store.resetProgress();
  }

  Future<void> _persistSettings() {
    return _store.saveSettings(
      autoCrossEnabled: _autoCrossEnabled,
      softMode: _softMode,
      showRules: _showRules,
      hapticsEnabled: _hapticsEnabled,
      skipHomeToGame: _skipHomeToGame,
      selectedSkinId: _selectedSkinId,
    );
  }
}
