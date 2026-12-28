import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../app/theme/app_color_theme.dart';
import '../../core/pets/pet_skin.dart';
import '../../core/storage/app_progress_store.dart';

/// Holds app-wide settings, theme, custom pet skin, and campaign progress.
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
       _selectedSkinId = initial.selectedSkinId,
       _selectedThemeId = initial.selectedThemeId,
       _customPetName = initial.customPetName,
       _customTreatPreset = TreatPreset.byName(initial.customTreatPreset),
       _customPetImageBytes = _decodeB64(initial.customPetImageB64),
       _customLifeImageBytes = _decodeB64(initial.customLifeImageB64),
       _customTheme = _decodeTheme(initial.customThemeJson);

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
  String _selectedThemeId;
  AppColorTheme? _customTheme;
  String _customPetName;
  TreatPreset _customTreatPreset;
  Uint8List? _customPetImageBytes;
  Uint8List? _customLifeImageBytes;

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
  String get selectedThemeId => _selectedThemeId;
  AppColorTheme? get customTheme => _customTheme;
  String get customPetName => _customPetName;
  TreatPreset get customTreatPreset => _customTreatPreset;
  Uint8List? get customPetImageBytes => _customPetImageBytes;
  Uint8List? get customLifeImageBytes => _customLifeImageBytes;

  bool get hasCustomPet => _customPetImageBytes != null;

  PetSkin? get customSkin {
    if (_customPetImageBytes == null) return null;
    return PetSkins.buildCustom(
      name: _customPetName,
      headBytes: _customPetImageBytes,
      treatPreset: _customTreatPreset,
      customLifeBytes: _customLifeImageBytes,
    );
  }

  PetSkin get activeSkin => PetSkins.byId(
    _selectedSkinId,
    customSkin: customSkin,
  );

  AppColorTheme get activeTheme => AppThemes.byId(
    _selectedThemeId,
    customTheme: _customTheme,
  );

  bool isLevelCompleted(int levelId) => _completedLevels.contains(levelId);

  int bestScoreFor(int levelId) => _bestScores[levelId] ?? 0;

  static Uint8List? _decodeB64(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } catch (_) {
      return null;
    }
  }

  static AppColorTheme? _decodeTheme(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return AppColorTheme.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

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
    _selectedThemeId = saved.selectedThemeId;
    _customTheme = _decodeTheme(saved.customThemeJson);
    _customPetName = saved.customPetName;
    _customTreatPreset = TreatPreset.byName(saved.customTreatPreset);
    _customPetImageBytes = _decodeB64(saved.customPetImageB64);
    _customLifeImageBytes = _decodeB64(saved.customLifeImageB64);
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

  Future<void> setSelectedThemeId(String themeId) async {
    if (_selectedThemeId == themeId) return;
    _selectedThemeId = themeId;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> saveCustomTheme(AppColorTheme theme) async {
    _customTheme = theme;
    _selectedThemeId = theme.id;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> saveCustomPet({
    required String name,
    required Uint8List headBytes,
    required TreatPreset treatPreset,
    Uint8List? lifeBytes,
  }) async {
    _customPetName = name.trim().isEmpty ? 'Мой питомец' : name.trim();
    _customPetImageBytes = headBytes;
    _customTreatPreset = treatPreset;
    _customLifeImageBytes = lifeBytes;
    _selectedSkinId = 'custom';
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
      selectedThemeId: _selectedThemeId,
      customThemeJson: _customTheme != null
          ? jsonEncode(_customTheme!.toJson())
          : null,
      customPetName: _customPetName,
      customPetImageB64: _customPetImageBytes != null
          ? base64Encode(_customPetImageBytes!)
          : null,
      customTreatPreset: _customTreatPreset.name,
      customLifeImageB64: _customLifeImageBytes != null
          ? base64Encode(_customLifeImageBytes!)
          : null,
    );
  }
}
