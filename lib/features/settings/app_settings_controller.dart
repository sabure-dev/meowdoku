import 'dart:convert';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../../app/theme/app_color_theme.dart';
import '../../core/auth/account_service.dart';
import '../../core/pets/pet_skin.dart';
import '../../core/storage/app_progress_store.dart';
import '../../core/storage/cloud_sync_service.dart';
import '../achievements/achievements.dart';
import '../cat_house/cat_house_catalog.dart';
import '../game/state/saved_level_session.dart';
import '../profile/avatar_frame.dart';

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
       _soundEnabled = initial.soundEnabled,
       _musicEnabled = initial.musicEnabled,
       _sfxVolume = initial.sfxVolume,
       _musicVolume = initial.musicVolume,
       _bgmMode = initial.bgmMode,
       _tileStyle = initial.tileStyle,
       _twoStepHints = initial.twoStepHints,
       _followSystemTheme = initial.followSystemTheme,
       _hasSeenTutorial = initial.hasSeenTutorial,
       _skipHomeToGame = initial.skipHomeToGame,
       _selectedSkinId = initial.selectedSkinId,
       _selectedThemeId = initial.selectedThemeId,
       _customPetName = initial.customPetName,
       _customTreatPreset = TreatPreset.byName(initial.customTreatPreset),
       _customPetImageBytes = _decodeB64(initial.customPetImageB64),
       _customLifeImageBytes = _decodeB64(initial.customLifeImageB64),
       _customTheme = _decodeTheme(initial.customThemeJson),
       _dailyStreak = initial.dailyStreak,
       _bestStreak = initial.bestStreak,
       _lastPlayedDate = initial.lastPlayedDate,
       _lastDailyDate = initial.lastDailyDate,
       _streakFreezes = initial.streakFreezes,
       _flawlessWins = initial.flawlessWins,
       _totalPetsPlaced = initial.totalPetsPlaced,
       _bestTimeSecondsBySize = Map<int, int>.from(
         initial.bestTimeSecondsBySize,
       ),
       _hasExpert9Win = initial.hasExpert9Win,
       _paws = initial.paws,
       _ownedRoomItems = <String>{
         ...CatHouseCatalog.defaultOwned,
         ...initial.ownedRoomItems,
       },
       _equippedRoomItems = <String, String>{
         ...CatHouseCatalog.defaultEquipped,
         ...initial.equippedRoomItems,
       },
       _lastRoomGiftDate = initial.lastRoomGiftDate,
       _petMood = initial.petMood,
       _starBattleCompleted = Set<int>.from(initial.starBattleCompleted),
       _cleanNoHintLevels = Set<int>.from(initial.cleanNoHintLevels),
       _profileName = initial.profileName,
       _profileAvatarSkinId = initial.profileAvatarSkinId,
       _profileAvatarBytes = _decodeB64(initial.profileAvatarB64),
       _profileFrame = AvatarFrame.byName(initial.profileFrameId),
       _savedSessions = _decodeSessions(initial.savedSessionsJson),
       _activityCounts = Map<String, int>.from(initial.activityCounts);

  final AppProgressStore _store;

  int _accountRevision = 0;
  int get accountRevision => _accountRevision;
  AccountSnapshot get accountSnapshot => AccountService.current();

  final Set<int> _completedLevels;
  final Map<int, int> _bestScores;
  int _totalScore;
  int _lastLevelId;
  bool _autoCrossEnabled;
  bool _softMode;
  bool _showRules;
  bool _hapticsEnabled;
  bool _soundEnabled;
  bool _musicEnabled;
  double _sfxVolume;
  double _musicVolume;
  String _bgmMode;
  String _tileStyle;
  bool _twoStepHints;
  bool _followSystemTheme;
  bool _hasSeenTutorial;
  Brightness _platformBrightness = Brightness.light;
  bool _skipHomeToGame;
  String _selectedSkinId;
  String _selectedThemeId;
  AppColorTheme? _customTheme;
  String _customPetName;
  TreatPreset _customTreatPreset;
  Uint8List? _customPetImageBytes;
  Uint8List? _customLifeImageBytes;
  int _dailyStreak;
  int _bestStreak;
  String? _lastPlayedDate;
  String? _lastDailyDate;
  int _streakFreezes;
  int _flawlessWins;
  int _totalPetsPlaced;
  final Map<int, int> _bestTimeSecondsBySize;
  bool _hasExpert9Win;
  int _paws;
  final Set<String> _ownedRoomItems;
  final Map<String, String> _equippedRoomItems;
  String? _lastRoomGiftDate;
  int _petMood;
  final Set<int> _starBattleCompleted;
  final Set<int> _cleanNoHintLevels;
  final Map<String, int> _activityCounts;
  String _profileName;
  String _profileAvatarSkinId;
  Uint8List? _profileAvatarBytes;
  AvatarFrame _profileFrame;
  final Map<int, SavedLevelSession> _savedSessions;

  Set<int> get completedLevels => Set<int>.unmodifiable(_completedLevels);
  Map<int, int> get bestScores => Map<int, int>.unmodifiable(_bestScores);
  int get totalScore => _totalScore;
  int get lastLevelId => _lastLevelId;
  bool get autoCrossEnabled => _autoCrossEnabled;
  bool get softMode => _softMode;
  bool get showRules => _showRules;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  double get sfxVolume => _sfxVolume;
  double get musicVolume => _musicVolume;
  String get bgmMode => _bgmMode;
  String get tileStyle => _tileStyle;
  bool get isCeramicTiles => _tileStyle != 'flat';
  bool get twoStepHints => _twoStepHints;
  bool get followSystemTheme => _followSystemTheme;
  bool get hasSeenTutorial => _hasSeenTutorial;
  bool get skipHomeToGame => _skipHomeToGame;
  String get selectedSkinId => _selectedSkinId;
  String get selectedThemeId => _selectedThemeId;
  AppColorTheme? get customTheme => _customTheme;
  String get customPetName => _customPetName;
  TreatPreset get customTreatPreset => _customTreatPreset;
  Uint8List? get customPetImageBytes => _customPetImageBytes;
  Uint8List? get customLifeImageBytes => _customLifeImageBytes;
  int get bestStreak => _bestStreak;
  int get streakFreezes => _streakFreezes;
  int get flawlessWins => _flawlessWins;
  int get totalPetsPlaced => _totalPetsPlaced;
  bool get hasExpert9Win => _hasExpert9Win;
  int get paws => _paws;
  Set<String> get ownedRoomItems => Set<String>.unmodifiable(_ownedRoomItems);
  Map<String, String> get equippedRoomItems =>
      Map<String, String>.unmodifiable(_equippedRoomItems);
  int get petMood => _petMood;
  Set<int> get starBattleCompleted =>
      Set<int>.unmodifiable(_starBattleCompleted);
  Map<String, int> get activityCounts =>
      Map<String, int>.unmodifiable(_activityCounts);
  bool isCleanNoHint(int levelId) => _cleanNoHintLevels.contains(levelId);

  Future<void> setBgmMode(String mode) async {
    if (_bgmMode == mode) return;
    _bgmMode = mode;
    notifyListeners();
    await _store.saveBgmMode(mode);
  }

  Future<void> setTileStyle(String style) async {
    if (_tileStyle == style) return;
    _tileStyle = style;
    notifyListeners();
    await _store.saveTileStyle(style);
  }

  bool get canClaimDailyRoomGift =>
      _lastRoomGiftDate != dateKey(DateTime.now());

  String equippedItemFor(RoomSlot slot) =>
      _equippedRoomItems[slot.name] ??
      CatHouseCatalog.defaultEquipped[slot.name] ??
      '';

  /// Returns ALL currently placed toys (multi-equip supported for [RoomSlot.toy]).
  Set<String> get equippedToys {
    final raw = _equippedRoomItems['toys'];
    if (raw != null) {
      if (raw.isEmpty) return const <String>{};
      return raw.split(',').where((s) => s.isNotEmpty).toSet();
    }
    final legacy = _equippedRoomItems[RoomSlot.toy.name];
    if (legacy != null && legacy.isNotEmpty) return <String>{legacy};
    return <String>{CatHouseCatalog.defaultEquipped[RoomSlot.toy.name]!};
  }

  bool isToyEquipped(String toyId) => equippedToys.contains(toyId);

  /// Returns ALL currently placed cozy/plant decor items (multi-equip supported
  /// for [RoomSlot.plant] so fairy lights, fireplace, plants, etc. combine!).
  Set<String> get equippedPlants {
    final raw = _equippedRoomItems['plants'];
    if (raw != null) {
      if (raw.isEmpty) return const <String>{};
      return raw
          .split(',')
          .where((s) => s.isNotEmpty && s != 'plant_none')
          .toSet();
    }
    final legacy = _equippedRoomItems[RoomSlot.plant.name];
    if (legacy != null && legacy.isNotEmpty && legacy != 'plant_none') {
      return <String>{legacy};
    }
    return const <String>{};
  }

  bool isPlantEquipped(String plantId) => plantId == 'plant_none'
      ? equippedPlants.isEmpty
      : equippedPlants.contains(plantId);

  /// Returns ALL currently placed garden conservatory items (multi-equip).
  Set<String> get equippedGardenItems {
    final raw = _equippedRoomItems['garden_items'];
    if (raw == null || raw.isEmpty) return const <String>{};
    return raw.split(',').where((s) => s.isNotEmpty).toSet();
  }

  bool isGardenItemEquipped(String id) => equippedGardenItems.contains(id);

  /// Returns ALL currently placed attic decor items (multi-equip).
  Set<String> get equippedAtticItems {
    final raw = _equippedRoomItems['attic_items'];
    if (raw == null || raw.isEmpty) return const <String>{};
    return raw.split(',').where((s) => s.isNotEmpty).toSet();
  }

  bool isAtticItemEquipped(String id) => equippedAtticItems.contains(id);

  /// Returns ALL currently placed kitchen decor items (multi-equip).
  Set<String> get equippedKitchenItems {
    final raw = _equippedRoomItems['kitchen_items'];
    if (raw == null || raw.isEmpty) return const <String>{};
    return raw.split(',').where((s) => s.isNotEmpty).toSet();
  }

  bool isKitchenItemEquipped(String id) => equippedKitchenItems.contains(id);

  Map<String, String> get catNames {
    final raw = _equippedRoomItems['cat_names_json'];
    if (raw == null || raw.isEmpty) return const <String, String>{};
    try {
      final dec = jsonDecode(raw) as Map<String, Object?>;
      return <String, String>{
        for (final e in dec.entries)
          if (e.value is String && (e.value as String).trim().isNotEmpty)
            e.key: (e.value as String).trim(),
      };
    } catch (_) {
      return const <String, String>{};
    }
  }

  String catNameFor(PetSkin skin) => catNames[skin.id] ?? skin.displayName;

  Map<String, String> get catAccessories {
    final raw = _equippedRoomItems['cat_acc_json'];
    if (raw == null || raw.isEmpty) return const <String, String>{};
    try {
      final dec = jsonDecode(raw) as Map<String, Object?>;
      return <String, String>{
        for (final e in dec.entries)
          if (e.value is String && e.value != 'acc_scarf')
            e.key: e.value as String,
      };
    } catch (_) {
      return const <String, String>{};
    }
  }

  String catAccessoryFor(String skinId) {
    final custom = catAccessories[skinId];
    if (custom != null) return custom == 'acc_scarf' ? 'acc_none' : custom;
    final global = equippedItemFor(RoomSlot.accessory);
    return global == 'acc_scarf' ? 'acc_none' : global;
  }

  Future<void> setCatProfile({
    required String skinId,
    required String name,
    required String accessoryId,
  }) async {
    final names = Map<String, String>.of(catNames);
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      names.remove(skinId);
    } else {
      names[skinId] = trimmed;
    }
    _equippedRoomItems['cat_names_json'] = jsonEncode(names);

    final accs = Map<String, String>.of(catAccessories);
    accs[skinId] = accessoryId == 'acc_scarf' ? 'acc_none' : accessoryId;
    _equippedRoomItems['cat_acc_json'] = jsonEncode(accs);

    notifyListeners();
    await _persistCatHouse();
  }

  bool ownsRoomItem(String id) => _ownedRoomItems.contains(id);
  Map<int, int> get bestTimeSecondsBySize =>
      Map<int, int>.unmodifiable(_bestTimeSecondsBySize);

  int? get overallBestTimeSeconds {
    if (_bestTimeSecondsBySize.isEmpty) return null;
    return _bestTimeSecondsBySize.values.reduce((a, b) => a < b ? a : b);
  }

  PlayerStatsSnapshot get statsSnapshot => PlayerStatsSnapshot(
    completedCount: _completedLevels.length,
    flawlessCount: _flawlessWins,
    bestStreak: _bestStreak,
    totalPetsPlaced: _totalPetsPlaced,
    hasExpert9Win: _hasExpert9Win,
    hasDailyWin: _lastDailyDate != null,
  );

  int get flawlessPercent {
    if (_completedLevels.isEmpty) return 0;
    return ((_flawlessWins / _completedLevels.length) * 100)
        .round()
        .clamp(0, 100);
  }
  String get profileName => _profileName;
  String get profileAvatarSkinId => _profileAvatarSkinId;
  Uint8List? get profileAvatarBytes => _profileAvatarBytes;
  String? get profileAvatarB64 =>
      _profileAvatarBytes != null && _profileAvatarBytes!.isNotEmpty
          ? base64Encode(_profileAvatarBytes!)
          : null;
  AvatarFrame get profileFrame => _profileFrame;
  PetSkin get profileAvatarSkin =>
      PetSkins.byId(_profileAvatarSkinId, customSkin: customSkin);

  static String dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  /// True if the player completed at least one level (solo, daily, or co-op) today.
  bool get playedToday => _lastPlayedDate == dateKey(DateTime.now());

  /// True if today's Daily Challenge is already completed.
  bool get dailyCompletedToday => _lastDailyDate == dateKey(DateTime.now());

  /// Current active daily streak (0 if missed more than 1 full day).
  int get currentStreak {
    if (_lastPlayedDate == null || _dailyStreak <= 0) return 0;
    final now = DateTime.now();
    final today = dateKey(now);
    final yesterday = dateKey(now.subtract(const Duration(days: 1)));
    final twoDaysAgo = dateKey(now.subtract(const Duration(days: 2)));
    if (_lastPlayedDate == today || _lastPlayedDate == yesterday) {
      return _dailyStreak;
    }
    if (_lastPlayedDate == twoDaysAgo && _streakFreezes > 0) {
      return _dailyStreak;
    }
    return 0;
  }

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

  AppColorTheme get activeTheme {
    final chosen = AppThemes.byId(
      _selectedThemeId,
      customTheme: _customTheme,
    );
    if (!_followSystemTheme) return chosen;
    if (_platformBrightness == Brightness.dark) return AppThemes.night;
    return chosen.isDark ? AppThemes.cream : chosen;
  }

  void setPlatformBrightness(Brightness brightness) {
    if (_platformBrightness == brightness) return;
    _platformBrightness = brightness;
    if (_followSystemTheme) notifyListeners();
  }

  bool isLevelCompleted(int levelId) => _completedLevels.contains(levelId);

  bool hasSavedSession(int levelId) =>
      _savedSessions[levelId]?.hasAnyMarks ?? false;

  SavedLevelSession? savedSessionFor(int levelId) => _savedSessions[levelId];

  int bestScoreFor(int levelId) => _bestScores[levelId] ?? 0;

  static Map<int, SavedLevelSession> _decodeSessions(String? raw) {
    if (raw == null || raw.isEmpty) return <int, SavedLevelSession>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      final out = <int, SavedLevelSession>{};
      for (final entry in decoded.entries) {
        final key = int.tryParse(entry.key);
        if (key != null && entry.value is Map<String, Object?>) {
          out[key] = SavedLevelSession.fromJson(
            entry.value! as Map<String, Object?>,
          );
        }
      }
      return out;
    } catch (_) {
      return <int, SavedLevelSession>{};
    }
  }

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
    _soundEnabled = saved.soundEnabled;
    _musicEnabled = saved.musicEnabled;
    _sfxVolume = saved.sfxVolume;
    _musicVolume = saved.musicVolume;
    _bgmMode = saved.bgmMode;
    _tileStyle = saved.tileStyle;
    _twoStepHints = saved.twoStepHints;
    _followSystemTheme = saved.followSystemTheme;
    _hasSeenTutorial = saved.hasSeenTutorial;
    _skipHomeToGame = saved.skipHomeToGame;
    _selectedSkinId = saved.selectedSkinId;
    _selectedThemeId = saved.selectedThemeId;
    _customTheme = _decodeTheme(saved.customThemeJson);
    _customPetName = saved.customPetName;
    _customTreatPreset = TreatPreset.byName(saved.customTreatPreset);
    _customPetImageBytes = _decodeB64(saved.customPetImageB64);
    _customLifeImageBytes = _decodeB64(saved.customLifeImageB64);
    _dailyStreak = saved.dailyStreak;
    _bestStreak = saved.bestStreak;
    _lastPlayedDate = saved.lastPlayedDate;
    _lastDailyDate = saved.lastDailyDate;
    _streakFreezes = saved.streakFreezes;
    _flawlessWins = saved.flawlessWins;
    _totalPetsPlaced = saved.totalPetsPlaced;
    _bestTimeSecondsBySize
      ..clear()
      ..addAll(saved.bestTimeSecondsBySize);
    _hasExpert9Win = saved.hasExpert9Win;
    _paws = saved.paws;
    _ownedRoomItems
      ..clear()
      ..addAll(CatHouseCatalog.defaultOwned)
      ..addAll(saved.ownedRoomItems);
    _equippedRoomItems
      ..clear()
      ..addAll(CatHouseCatalog.defaultEquipped)
      ..addAll(saved.equippedRoomItems);
    _lastRoomGiftDate = saved.lastRoomGiftDate;
    _petMood = saved.petMood;
    _starBattleCompleted
      ..clear()
      ..addAll(saved.starBattleCompleted);
    _cleanNoHintLevels
      ..clear()
      ..addAll(saved.cleanNoHintLevels);
    _profileName = saved.profileName;
    _profileAvatarSkinId = saved.profileAvatarSkinId;
    _profileAvatarBytes = _decodeB64(saved.profileAvatarB64);
    _profileFrame = AvatarFrame.byName(saved.profileFrameId);
    _savedSessions
      ..clear()
      ..addAll(_decodeSessions(saved.savedSessionsJson));
    _activityCounts
      ..clear()
      ..addAll(saved.activityCounts);
    notifyListeners();
  }

  void _bumpStreakForToday() {
    final now = DateTime.now();
    final today = dateKey(now);
    final yesterday = dateKey(now.subtract(const Duration(days: 1)));
    final twoDaysAgo = dateKey(now.subtract(const Duration(days: 2)));
    if (_lastPlayedDate == today) {
      // Already counted today.
    } else if (_lastPlayedDate == yesterday) {
      _dailyStreak++;
      if (_dailyStreak % 7 == 0 && _streakFreezes < 2) _streakFreezes++;
    } else if (_lastPlayedDate == twoDaysAgo && _streakFreezes > 0) {
      // Auto-consume 1 streak freeze to protect the missed day!
      _streakFreezes--;
      _dailyStreak++;
      if (_dailyStreak % 7 == 0 && _streakFreezes < 2) _streakFreezes++;
    } else {
      _dailyStreak = 1;
    }
    _lastPlayedDate = today;
    _activityCounts[today] = (_activityCounts[today] ?? 0) + 1;
    _store.saveActivityCounts(_activityCounts);
    if (_dailyStreak > _bestStreak) _bestStreak = _dailyStreak;
  }

  Future<void> _saveProgressSnapshot() {
    return _store.saveProgress(
      completedLevels: _completedLevels,
      bestScores: _bestScores,
      totalScore: _totalScore,
      lastLevelId: _lastLevelId,
      dailyStreak: _dailyStreak,
      bestStreak: _bestStreak,
      lastPlayedDate: _lastPlayedDate,
      lastDailyDate: _lastDailyDate,
      streakFreezes: _streakFreezes,
      flawlessWins: _flawlessWins,
      totalPetsPlaced: _totalPetsPlaced,
      bestTimeSecondsBySize: _bestTimeSecondsBySize,
      hasExpert9Win: _hasExpert9Win,
    );
  }

  Future<void> recordLevelCompleted({
    required int levelId,
    required int levelScore,
    required int nextLevelId,
    int? boardSize,
    int? mistakes,
    int hintsUsed = 0,
    int? elapsedSeconds,
  }) async {
    _completedLevels.add(levelId);
    if (mistakes == 0 && hintsUsed == 0) {
      if (_cleanNoHintLevels.add(levelId)) {
        _store.saveCleanNoHintLevels(_cleanNoHintLevels);
      }
    }
    final prevBest = _bestScores[levelId] ?? 0;
    if (levelScore > prevBest) {
      _totalScore += levelScore - prevBest;
      _bestScores[levelId] = levelScore;
    }
    if (mistakes == 0) _flawlessWins++;
    if (boardSize != null) {
      _totalPetsPlaced += boardSize;
      if (boardSize >= 9) _hasExpert9Win = true;
      if (elapsedSeconds != null && elapsedSeconds > 0) {
        final prevTime = _bestTimeSecondsBySize[boardSize];
        if (prevTime == null || elapsedSeconds < prevTime) {
          _bestTimeSecondsBySize[boardSize] = elapsedSeconds;
        }
      }
    }
    _lastLevelId = nextLevelId;
    _paws += ((boardSize ?? 5) >= 8 ? 25 : 15) + (mistakes == 0 ? 10 : 0);
    _bumpStreakForToday();
    notifyListeners();
    await _saveProgressSnapshot();
    await _persistCatHouse();
    _pushLeaderboardQuietly();
  }

  /// Marks today's Daily Challenge completed, awards points, and keeps streak.
  Future<void> recordDailyCompleted({required int levelScore}) async {
    final today = dateKey(DateTime.now());
    if (_lastDailyDate != today) {
      _totalScore += levelScore + 50;
      _paws += 40;
      _lastDailyDate = today;
    }
    _bumpStreakForToday();
    notifyListeners();
    await _saveProgressSnapshot();
    await _persistCatHouse();
    _pushLeaderboardQuietly();
  }

  /// Records a Co-op or Versus completion so multiplayer also keeps streak.
  Future<void> recordMultiplayerCompleted({
    int? campaignLevelId,
    required int earnedScore,
  }) async {
    if (campaignLevelId != null) {
      _completedLevels.add(campaignLevelId);
      final prevBest = _bestScores[campaignLevelId] ?? 0;
      if (earnedScore > prevBest) {
        _totalScore += earnedScore - prevBest;
        _bestScores[campaignLevelId] = earnedScore;
      } else {
        _totalScore += 30;
      }
    } else {
      _totalScore += earnedScore;
    }
    _paws += 30;
    _bumpStreakForToday();
    notifyListeners();
    await _saveProgressSnapshot();
    await _persistCatHouse();
    _pushLeaderboardQuietly();
  }

  Future<void> recordStarBattleCompleted({
    required int puzzleId,
    required int earnedScore,
    required int mistakes,
  }) async {
    final isNew = _starBattleCompleted.add(puzzleId);
    _totalScore += isNew ? earnedScore : 40;
    _paws += mistakes == 0 ? 75 : 55;
    _bumpStreakForToday();
    notifyListeners();
    await _saveProgressSnapshot();
    await _store.saveStarBattleCompleted(_starBattleCompleted);
    await _persistCatHouse();
    _pushLeaderboardQuietly();
  }

  /// Awards bonus paws & keeps streak after completing a 3-level Cat Express marathon.
  Future<void> recordMarathonCompleted({required int totalScoreEarned}) async {
    _totalScore += totalScoreEarned;
    _paws += 90;
    _bumpStreakForToday();
    notifyListeners();
    await _saveProgressSnapshot();
    await _persistCatHouse();
    _pushLeaderboardQuietly();
  }

  Future<void> addPaws(int amount) async {
    if (amount <= 0) return;
    _paws += amount;
    notifyListeners();
    await _persistCatHouse();
  }

  Future<bool> claimDailyRoomGift() async {
    final today = dateKey(DateTime.now());
    if (_lastRoomGiftDate == today) return false;
    _lastRoomGiftDate = today;
    _paws += 25;
    _petMood = (_petMood + 12).clamp(0, 100);
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  // ---- Living Garden & Kitchen daily interactions ----
  bool get canWaterTreeToday =>
      _equippedRoomItems['tree_water_date'] != dateKey(DateTime.now());

  Future<bool> waterTreeToday() async {
    final today = dateKey(DateTime.now());
    if (_equippedRoomItems['tree_water_date'] == today) return false;
    _equippedRoomItems['tree_water_date'] = today;
    _paws += 10;
    _petMood = (_petMood + 8).clamp(0, 100);
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  bool get canHarvestBlossomToday =>
      _equippedRoomItems['tree_blossom_date'] != dateKey(DateTime.now());

  Future<bool> harvestBlossomToday() async {
    final today = dateKey(DateTime.now());
    if (_equippedRoomItems['tree_blossom_date'] == today) return false;
    _equippedRoomItems['tree_blossom_date'] = today;
    _paws += 12;
    _petMood = (_petMood + 6).clamp(0, 100);
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  bool canWaterFriendTreeToday(String friendId) =>
      _equippedRoomItems['friend_water_${friendId}_date'] !=
      dateKey(DateTime.now());

  Future<bool> markFriendTreeWatered(String friendId) async {
    final key = 'friend_water_${friendId}_date';
    final today = dateKey(DateTime.now());
    if (_equippedRoomItems[key] == today) return false;
    _equippedRoomItems[key] = today;
    _paws += 5;
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  bool get canBrewTeaToday =>
      _equippedRoomItems['kitchen_tea_date'] != dateKey(DateTime.now());

  Future<bool> brewKitchenTeaToday() async {
    final today = dateKey(DateTime.now());
    if (_equippedRoomItems['kitchen_tea_date'] == today) return false;
    _equippedRoomItems['kitchen_tea_date'] = today;
    _paws += 15;
    _petMood = (_petMood + 10).clamp(0, 100);
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  Future<bool> spendPaws(int amount) async {
    if (amount <= 0) return true;
    if (_paws < amount) return false;
    _paws -= amount;
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  Map<String, int> get discoveredVisitors {
    final raw = _equippedRoomItems['visitors_json'];
    if (raw == null || raw.isEmpty) return const <String, int>{};
    try {
      final dec = jsonDecode(raw) as Map<String, Object?>;
      return <String, int>{
        for (final e in dec.entries)
          if (e.value is num) e.key: (e.value! as num).toInt(),
      };
    } catch (_) {
      return const <String, int>{};
    }
  }

  Future<void> recordVisitorMet(String visitorId) async {
    final map = Map<String, int>.of(discoveredVisitors);
    map[visitorId] = (map[visitorId] ?? 0) + 1;
    _equippedRoomItems['visitors_json'] = jsonEncode(map);
    notifyListeners();
    await _persistCatHouse();
  }

  Map<String, Offset> get furnitureLayout {
    final raw = _equippedRoomItems['layout_json'];
    if (raw == null || raw.isEmpty) return const <String, Offset>{};
    try {
      final dec = jsonDecode(raw) as Map<String, Object?>;
      final out = <String, Offset>{};
      for (final e in dec.entries) {
        final v = e.value;
        if (v is List && v.length == 2 && v[0] is num && v[1] is num) {
          out[e.key] = Offset(
            (v[0] as num).toDouble(),
            (v[1] as num).toDouble(),
          );
        }
      }
      return out;
    } catch (_) {
      return const <String, Offset>{};
    }
  }

  Future<void> saveFurnitureOffset(String key, Offset value) async {
    final map = Map<String, Offset>.of(furnitureLayout);
    map[key] = value;
    _equippedRoomItems['layout_json'] = jsonEncode(<String, List<double>>{
      for (final e in map.entries)
        e.key: <double>[
          double.parse(e.value.dx.toStringAsFixed(3)),
          double.parse(e.value.dy.toStringAsFixed(3)),
        ],
    });
    notifyListeners();
    await _persistCatHouse();
  }

  Future<void> resetFurnitureLayout() async {
    _equippedRoomItems.remove('layout_json');
    _equippedRoomItems.remove('flips_json');
    notifyListeners();
    await _persistCatHouse();
  }

  /// Keys of furniture items horizontally flipped by the user in Design mode.
  Set<String> get furnitureFlips {
    final raw = _equippedRoomItems['flips_json'];
    if (raw == null || raw.isEmpty) return const <String>{};
    return raw.split(',').where((s) => s.isNotEmpty).toSet();
  }

  bool isFurnitureFlipped(String key) => furnitureFlips.contains(key);

  Future<void> toggleFurnitureFlip(String key) async {
    final flips = Set<String>.from(furnitureFlips);
    if (!flips.remove(key)) flips.add(key);
    _equippedRoomItems['flips_json'] = flips.join(',');
    notifyListeners();
    await _persistCatHouse();
  }

  Future<void> boostPetMood(int delta) async {
    final next = (_petMood + delta).clamp(0, 100);
    if (next == _petMood) return;
    _petMood = next;
    notifyListeners();
    await _persistCatHouse();
  }

  Future<bool> buyOrEquipRoomItem(RoomItem item) async {
    final justBought = !_ownedRoomItems.contains(item.id);
    if (justBought) {
      if (_paws < item.price) return false;
      _paws -= item.price;
      _ownedRoomItems.add(item.id);
    }
    if (item.slot == RoomSlot.toy) {
      final toys = Set<String>.from(equippedToys);
      if (justBought) {
        toys.add(item.id);
      } else if (!toys.remove(item.id)) {
        toys.add(item.id);
      }
      _equippedRoomItems['toys'] = toys.join(',');
      if (toys.isNotEmpty) {
        _equippedRoomItems[RoomSlot.toy.name] = toys.first;
      }
    } else if (item.slot == RoomSlot.garden) {
      final g = Set<String>.from(equippedGardenItems);
      if (justBought) {
        g.add(item.id);
      } else if (!g.remove(item.id)) {
        g.add(item.id);
      }
      _equippedRoomItems['garden_items'] = g.join(',');
    } else if (item.slot == RoomSlot.attic) {
      final a = Set<String>.from(equippedAtticItems);
      if (justBought) {
        a.add(item.id);
      } else if (!a.remove(item.id)) {
        a.add(item.id);
      }
      _equippedRoomItems['attic_items'] = a.join(',');
    } else if (item.slot == RoomSlot.kitchen) {
      final k = Set<String>.from(equippedKitchenItems);
      if (justBought) {
        k.add(item.id);
      } else if (!k.remove(item.id)) {
        k.add(item.id);
      }
      _equippedRoomItems['kitchen_items'] = k.join(',');
    } else if (item.slot == RoomSlot.plant) {
      if (item.id == 'plant_none') {
        _equippedRoomItems['plants'] = '';
        _equippedRoomItems[RoomSlot.plant.name] = 'plant_none';
      } else {
        final plants = Set<String>.from(equippedPlants);
        if (justBought) {
          plants.add(item.id);
        } else if (!plants.remove(item.id)) {
          plants.add(item.id);
        }
        _equippedRoomItems['plants'] = plants.join(',');
        _equippedRoomItems[RoomSlot.plant.name] =
            plants.isNotEmpty ? plants.first : 'plant_none';
      }
    } else {
      _equippedRoomItems[item.slot.name] = item.id;
    }
    _petMood = (_petMood + 8).clamp(0, 100);
    notifyListeners();
    await _persistCatHouse();
    return true;
  }

  Future<void> _persistCatHouse() => _store.saveCatHouse(
    paws: _paws,
    ownedItems: _ownedRoomItems,
    equippedItems: _equippedRoomItems,
    lastGiftDate: _lastRoomGiftDate,
    petMood: _petMood,
  );

  Future<void> setLastLevelId(int levelId) async {
    if (_lastLevelId == levelId) return;
    _lastLevelId = levelId;
    notifyListeners();
    await _saveProgressSnapshot();
  }

  Future<void> saveProfile({
    required String name,
    required String avatarSkinId,
    Uint8List? avatarBytes,
    required AvatarFrame frame,
  }) async {
    _profileName = name.trim().isEmpty ? 'Игрок' : name.trim();
    _profileAvatarSkinId = avatarSkinId;
    _profileAvatarBytes = avatarBytes;
    _profileFrame = frame;
    notifyListeners();
    await _store.saveProfile(
      profileName: _profileName,
      profileAvatarSkinId: _profileAvatarSkinId,
      profileAvatarB64: _profileAvatarBytes != null
          ? base64Encode(_profileAvatarBytes!)
          : null,
      profileFrameId: _profileFrame.name,
    );
    _pushLeaderboardQuietly(updateAvatar: true);
    // If signed into a permanent account, push the newly edited profile
    // (including cleared/changed avatar photo & default skin!) so remote wins
    // don't roll back the user's change.
    if (accountSnapshot.isLinked) {
      syncWithCloud(preferLocalProfile: true);
    }
  }

  void _pushLeaderboardQuietly({bool updateAvatar = false}) {
    CloudSyncService.pushProfileSummary(
      nickname: _profileName,
      avatarSkinId: _profileAvatarSkinId,
      frameId: _profileFrame.name,
      totalScore: _totalScore,
      completedCount: _completedLevels.length,
      dailyStreak: currentStreak,
      avatarB64: profileAvatarB64,
      updateAvatarB64: updateAvatar,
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

  Future<void> setSoundEnabled(bool value) async {
    if (_soundEnabled == value) return;
    _soundEnabled = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setMusicEnabled(bool value) async {
    if (_musicEnabled == value) return;
    _musicEnabled = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setSfxVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if ((_sfxVolume - clamped).abs() < 0.005) return;
    _sfxVolume = clamped;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setMusicVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    if ((_musicVolume - clamped).abs() < 0.005) return;
    _musicVolume = clamped;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setTwoStepHints(bool value) async {
    if (_twoStepHints == value) return;
    _twoStepHints = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setFollowSystemTheme(bool value) async {
    if (_followSystemTheme == value) return;
    _followSystemTheme = value;
    notifyListeners();
    await _persistSettings();
  }

  Future<void> setHasSeenTutorial(bool value) async {
    if (_hasSeenTutorial == value) return;
    _hasSeenTutorial = value;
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

  Future<void> saveLevelSession(SavedLevelSession session) async {
    if (!session.hasAnyMarks) {
      await clearLevelSession(session.levelId);
      return;
    }
    _savedSessions[session.levelId] = session;
    await _persistSessions();
  }

  Future<void> clearLevelSession(int levelId) async {
    if (_savedSessions.remove(levelId) == null) return;
    notifyListeners();
    await _persistSessions();
  }

  Future<void> _persistSessions() {
    final encoded = jsonEncode(<String, Object?>{
      for (final e in _savedSessions.entries) '${e.key}': e.value.toJson(),
    });
    return _store.saveSessionsJson(encoded);
  }

  /// Exports portable player progress (including full Cat House!) for safe
  /// cross-device cloud sync and offline Web ↔ Android ↔ iPhone transfer codes.
  Map<String, Object?> exportCloudProgress({
    bool includeAvatarBytes = true,
  }) => <String, Object?>{
    'completedLevels': _completedLevels.toList(growable: false),
    'bestScores': <String, int>{
      for (final e in _bestScores.entries) '${e.key}': e.value,
    },
    'totalScore': _totalScore,
    'lastLevelId': _lastLevelId,
    'dailyStreak': _dailyStreak,
    'bestStreak': _bestStreak,
    'lastPlayedDate': _lastPlayedDate,
    'lastDailyDate': _lastDailyDate,
    'streakFreezes': _streakFreezes,
    'flawlessWins': _flawlessWins,
    'totalPetsPlaced': _totalPetsPlaced,
    'bestTimes': <String, int>{
      for (final e in _bestTimeSecondsBySize.entries) '${e.key}': e.value,
    },
    'hasExpert9Win': _hasExpert9Win,
    'paws': _paws,
    'ownedRoomItems': _ownedRoomItems.toList(growable: false),
    'equippedRoomItems': Map<String, String>.of(_equippedRoomItems),
    'petMood': _petMood,
    'profileName': _profileName,
    'profileAvatarSkinId': _profileAvatarSkinId,
    'profileFrameId': _profileFrame.name,
    if (includeAvatarBytes && _profileAvatarBytes != null)
      'profileAvatarB64': base64Encode(_profileAvatarBytes!),
  };

  /// Encodes full progress (levels, streaks, paws, all 4 Cat House rooms,
  /// visitors, layout & flips) into a portable Web ↔ APK transfer code.
  String exportTransferCode() {
    final jsonStr = jsonEncode(
      exportCloudProgress(includeAvatarBytes: false),
    );
    return 'MEOW1:${base64Url.encode(utf8.encode(jsonStr))}';
  }

  /// Safely merges progress from a `MEOW1:...` transfer code into this device
  /// using union/max semantics so no levels or purchased items are ever lost.
  Future<bool> importTransferCode(String raw) async {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('MEOW1:')) return false;
    try {
      final b64 = trimmed.substring('MEOW1:'.length).replaceAll(RegExp(r'\s+'), '');
      final decoded = jsonDecode(utf8.decode(base64Url.decode(b64)));
      if (decoded is! Map) return false;
      final incoming = Map<String, Object?>.from(decoded);
      final merged = _mergeCloudPayloads(exportCloudProgress(), incoming);
      await _applyMergedPayload(merged);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Map<String, Object?> _mergeCloudPayloads(
    Map<String, Object?> local,
    Map<String, Object?> remote, {
    bool preferLocalProfile = false,
  }) {
    final completed = <int>{
      ...(local['completedLevels'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<int>(),
      ...(remote['completedLevels'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<int>(),
    };
    final owned = <String>{
      ...CatHouseCatalog.defaultOwned,
      ...(local['ownedRoomItems'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>(),
      ...(remote['ownedRoomItems'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>(),
    };
    final equipped = <String, String>{...CatHouseCatalog.defaultEquipped};
    if (local['equippedRoomItems'] is Map) {
      for (final e in (local['equippedRoomItems'] as Map).entries) {
        if (e.value is String) equipped['${e.key}'] = e.value as String;
      }
    }
    if (remote['equippedRoomItems'] is Map) {
      for (final e in (remote['equippedRoomItems'] as Map).entries) {
        if (e.value is String) equipped['${e.key}'] = e.value as String;
      }
    }
    final bestScores = <String, int>{};
    for (final src in <Object?>[local['bestScores'], remote['bestScores']]) {
      if (src is Map) {
        for (final e in src.entries) {
          final v = e.value;
          if (v is int) {
            final k = '${e.key}';
            if ((bestScores[k] ?? 0) < v) bestScores[k] = v;
          }
        }
      }
    }
    final bestTimes = <String, int>{};
    for (final src in <Object?>[local['bestTimes'], remote['bestTimes']]) {
      if (src is Map) {
        for (final e in src.entries) {
          final v = e.value;
          if (v is int && v > 0) {
            final k = '${e.key}';
            if (bestTimes[k] == null || v < bestTimes[k]!) bestTimes[k] = v;
          }
        }
      }
    }
    int maxInt(String key) {
      final a = local[key] as int? ?? 0;
      final b = remote[key] as int? ?? 0;
      return a > b ? a : b;
    }

    String? latestDate(String key) {
      final a = local[key] as String?;
      final b = remote[key] as String?;
      if (a == null) return b;
      if (b == null) return a;
      return a.compareTo(b) >= 0 ? a : b;
    }

    String pickNonDefault(String key, String defaultValue) {
      final r = (remote[key] as String? ?? '').trim();
      final l = (local[key] as String? ?? '').trim();
      if (preferLocalProfile) {
        return l.isNotEmpty ? l : (r.isNotEmpty ? r : defaultValue);
      }
      if (r.isNotEmpty && r != defaultValue) return r;
      if (l.isNotEmpty && l != defaultValue) return l;
      return r.isNotEmpty ? r : (l.isNotEmpty ? l : defaultValue);
    }

    final remoteAvatar = remote['profileAvatarB64'] as String?;
    final localAvatar = local['profileAvatarB64'] as String?;
    final String? pickedAvatar;
    if (preferLocalProfile) {
      pickedAvatar =
          (localAvatar != null && localAvatar.isNotEmpty) ? localAvatar : null;
    } else if (remote.containsKey('profileAvatarSkinId')) {
      pickedAvatar =
          (remoteAvatar != null && remoteAvatar.isNotEmpty)
              ? remoteAvatar
              : null;
    } else {
      pickedAvatar =
          (localAvatar != null && localAvatar.isNotEmpty) ? localAvatar : null;
    }

    return <String, Object?>{
      'completedLevels': completed.toList(growable: false),
      'bestScores': bestScores,
      'totalScore': maxInt('totalScore'),
      'lastLevelId': maxInt('lastLevelId') == 0 ? 1 : maxInt('lastLevelId'),
      'dailyStreak': maxInt('dailyStreak'),
      'bestStreak': maxInt('bestStreak'),
      'lastPlayedDate': latestDate('lastPlayedDate'),
      'lastDailyDate': latestDate('lastDailyDate'),
      'streakFreezes': maxInt('streakFreezes'),
      'flawlessWins': maxInt('flawlessWins'),
      'totalPetsPlaced': maxInt('totalPetsPlaced'),
      'bestTimes': bestTimes,
      'hasExpert9Win': (local['hasExpert9Win'] == true) ||
          (remote['hasExpert9Win'] == true),
      'paws': maxInt('paws'),
      'ownedRoomItems': owned.toList(growable: false),
      'equippedRoomItems': equipped,
      'petMood': maxInt('petMood').clamp(0, 100),
      'profileName': pickNonDefault('profileName', 'Игрок'),
      'profileAvatarSkinId': pickNonDefault('profileAvatarSkinId', 'cat'),
      'profileFrameId': pickNonDefault('profileFrameId', 'gold'),
      'profileAvatarB64': ?pickedAvatar,
    };
  }

  Future<void> _applyMergedPayload(
    Map<String, Object?> merged, {
    bool syncAvatarClear = false,
  }) async {
    _completedLevels
      ..clear()
      ..addAll(
        (merged['completedLevels'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<int>(),
      );
    _bestScores.clear();
    final bs = merged['bestScores'];
    if (bs is Map) {
      for (final e in bs.entries) {
        final k = int.tryParse('${e.key}');
        final v = e.value;
        if (k != null && v is int) _bestScores[k] = v;
      }
    }
    _bestTimeSecondsBySize.clear();
    final bt = merged['bestTimes'];
    if (bt is Map) {
      for (final e in bt.entries) {
        final k = int.tryParse('${e.key}');
        final v = e.value;
        if (k != null && v is int) _bestTimeSecondsBySize[k] = v;
      }
    }
    _totalScore = merged['totalScore'] as int? ?? _totalScore;
    _lastLevelId = merged['lastLevelId'] as int? ?? _lastLevelId;
    _dailyStreak = merged['dailyStreak'] as int? ?? _dailyStreak;
    _bestStreak = merged['bestStreak'] as int? ?? _bestStreak;
    _lastPlayedDate = merged['lastPlayedDate'] as String? ?? _lastPlayedDate;
    _lastDailyDate = merged['lastDailyDate'] as String? ?? _lastDailyDate;
    _streakFreezes = merged['streakFreezes'] as int? ?? _streakFreezes;
    _flawlessWins = merged['flawlessWins'] as int? ?? _flawlessWins;
    _totalPetsPlaced = merged['totalPetsPlaced'] as int? ?? _totalPetsPlaced;
    _hasExpert9Win = merged['hasExpert9Win'] == true;
    _paws = merged['paws'] as int? ?? _paws;
    _petMood = (merged['petMood'] as int? ?? _petMood).clamp(0, 100);
    if (merged['ownedRoomItems'] is List) {
      _ownedRoomItems
        ..clear()
        ..addAll(CatHouseCatalog.defaultOwned)
        ..addAll((merged['ownedRoomItems'] as List).whereType<String>());
    }
    if (merged['equippedRoomItems'] is Map) {
      _equippedRoomItems
        ..clear()
        ..addAll(CatHouseCatalog.defaultEquipped);
      for (final e in (merged['equippedRoomItems'] as Map).entries) {
        if (e.value is String) {
          _equippedRoomItems['${e.key}'] = e.value as String;
        }
      }
    }
    var profileChanged = false;
    final pn = merged['profileName'] as String?;
    if (pn != null && pn.trim().isNotEmpty) {
      _profileName = pn.trim();
      profileChanged = true;
    }
    final pas = merged['profileAvatarSkinId'] as String?;
    if (pas != null && pas.isNotEmpty) {
      _profileAvatarSkinId = pas;
      profileChanged = true;
    }
    final pab = merged['profileAvatarB64'] as String?;
    if (pab != null && pab.isNotEmpty) {
      final decoded = _decodeB64(pab);
      if (decoded != null) {
        _profileAvatarBytes = decoded;
        profileChanged = true;
      }
    } else if (syncAvatarClear && _profileAvatarBytes != null) {
      _profileAvatarBytes = null;
      profileChanged = true;
    }
    final pf = merged['profileFrameId'] as String?;
    if (pf != null && pf.isNotEmpty) {
      _profileFrame = AvatarFrame.byName(pf);
      profileChanged = true;
    }
    if (profileChanged) {
      await _store.saveProfile(
        profileName: _profileName,
        profileAvatarSkinId: _profileAvatarSkinId,
        profileAvatarB64: _profileAvatarBytes != null
            ? base64Encode(_profileAvatarBytes!)
            : null,
        profileFrameId: _profileFrame.name,
      );
    }
    notifyListeners();
    await _saveProgressSnapshot();
    await _persistCatHouse();
  }

  /// Syncs progress with Supabase cloud backup using safe union/max merge.
  /// When [preferLocalProfile] is true (after a local profile edit or initial
  /// account link), the local nickname, avatar skin, frame, and photo win over
  /// the older remote snapshot instead of being rolled back.
  Future<bool> syncWithCloud({bool preferLocalProfile = false}) async {
    try {
      final merged = await CloudSyncService.syncProgress(
        localPayload: exportCloudProgress(),
        merge: (local, remote) => _mergeCloudPayloads(
          local,
          remote,
          preferLocalProfile: preferLocalProfile,
        ),
      );
      if (merged == null) return false;
      await _applyMergedPayload(merged, syncAvatarClear: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Links a login/email + password to the CURRENT anonymous user so the exact
  /// same `auth.uid()`, friend code, friends list, leaderboard row & Cat House
  /// are shared across Android APK, iPhone PWA, and Web.
  Future<AccountResult> linkAccount({
    required String loginOrEmail,
    required String password,
  }) async {
    final res = await AccountService.linkCurrentUser(
      loginOrEmail: loginOrEmail,
      password: password,
    );
    if (res.ok) {
      await syncWithCloud(preferLocalProfile: true);
      _pushLeaderboardQuietly(updateAvatar: true);
      _accountRevision++;
      notifyListeners();
    }
    return res;
  }

  /// Signs into an existing permanent account so this device joins the exact
  /// same profile (`MEOW-XXXX`), friends list, and leaderboard entry, then
  /// safely merges any local progress into `user_progress`.
  Future<AccountResult> signInAccount({
    required String loginOrEmail,
    required String password,
  }) async {
    final res = await AccountService.signInExisting(
      loginOrEmail: loginOrEmail,
      password: password,
    );
    if (res.ok) {
      await syncWithCloud();
      _accountRevision++;
      notifyListeners();
    }
    return res;
  }

  Future<void> signOutAccount() async {
    await AccountService.signOut();
    _accountRevision++;
    notifyListeners();
  }

  Future<void> resetProgress() async {
    _completedLevels.clear();
    _bestScores.clear();
    _totalScore = 0;
    _lastLevelId = 1;
    _dailyStreak = 0;
    _bestStreak = 0;
    _lastPlayedDate = null;
    _lastDailyDate = null;
    _savedSessions.clear();
    notifyListeners();
    await _store.resetProgress();
  }

  Future<void> _persistSettings() {
    return _store.saveSettings(
      autoCrossEnabled: _autoCrossEnabled,
      softMode: _softMode,
      showRules: _showRules,
      hapticsEnabled: _hapticsEnabled,
      soundEnabled: _soundEnabled,
      musicEnabled: _musicEnabled,
      sfxVolume: _sfxVolume,
      musicVolume: _musicVolume,
      twoStepHints: _twoStepHints,
      followSystemTheme: _followSystemTheme,
      hasSeenTutorial: _hasSeenTutorial,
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
