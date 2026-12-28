import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persisted snapshot of player settings, theme, custom pet, and progress.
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
    this.soundEnabled = true,
    this.musicEnabled = true,
    this.sfxVolume = 0.72,
    this.musicVolume = 0.24,
    this.bgmMode = 'music_box',
    this.tileStyle = 'ceramic',
    this.twoStepHints = true,
    this.followSystemTheme = false,
    this.hasSeenTutorial = false,
    this.skipHomeToGame = false,
    this.selectedSkinId = 'cat',
    this.selectedThemeId = 'cream',
    this.customThemeJson,
    this.customPetName = 'Мой питомец',
    this.customPetImageB64,
    this.customTreatPreset = 'fish',
    this.customLifeImageB64,
    this.dailyStreak = 0,
    this.bestStreak = 0,
    this.lastPlayedDate,
    this.lastDailyDate,
    this.streakFreezes = 1,
    this.flawlessWins = 0,
    this.totalPetsPlaced = 0,
    this.bestTimeSecondsBySize = const <int, int>{},
    this.hasExpert9Win = false,
    this.paws = 60,
    this.ownedRoomItems = const <String>{},
    this.equippedRoomItems = const <String, String>{},
    this.lastRoomGiftDate,
    this.petMood = 70,
    this.starBattleCompleted = const <int>{},
    this.cleanNoHintLevels = const <int>{},
    this.profileName = 'Игрок',
    this.profileAvatarSkinId = 'cat',
    this.profileAvatarB64,
    this.profileFrameId = 'gold',
    this.savedSessionsJson,
    this.activityCounts = const <String, int>{},
  });

  final Set<int> completedLevels;
  final Map<int, int> bestScores;
  final int totalScore;
  final int lastLevelId;
  final bool autoCrossEnabled;
  final bool softMode;
  final bool showRules;
  final bool hapticsEnabled;
  final bool soundEnabled;
  final bool musicEnabled;
  final double sfxVolume;
  final double musicVolume;
  final String bgmMode;
  final String tileStyle;
  final bool twoStepHints;
  final bool followSystemTheme;
  final bool hasSeenTutorial;
  final bool skipHomeToGame;
  final String selectedSkinId;
  final String selectedThemeId;
  final String? customThemeJson;
  final String customPetName;
  final String? customPetImageB64;
  final String customTreatPreset;
  final String? customLifeImageB64;
  final int dailyStreak;
  final int bestStreak;
  final String? lastPlayedDate;
  final String? lastDailyDate;
  final int streakFreezes;
  final int flawlessWins;
  final int totalPetsPlaced;
  final Map<int, int> bestTimeSecondsBySize;
  final bool hasExpert9Win;
  final int paws;
  final Set<String> ownedRoomItems;
  final Map<String, String> equippedRoomItems;
  final String? lastRoomGiftDate;
  final int petMood;
  final Set<int> starBattleCompleted;
  final Set<int> cleanNoHintLevels;
  final String profileName;
  final String profileAvatarSkinId;
  final String? profileAvatarB64;
  final String profileFrameId;
  final String? savedSessionsJson;
  final Map<String, int> activityCounts;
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
  static const String _kSound = 'sound_enabled';
  static const String _kMusic = 'music_enabled';
  static const String _kSfxVolume = 'sfx_volume';
  static const String _kMusicVolume = 'music_volume';
  static const String _kBgmMode = 'bgm_mode';
  static const String _kTileStyle = 'tile_style';
  static const String _kTwoStepHints = 'two_step_hints';
  static const String _kFollowSystemTheme = 'follow_system_theme';
  static const String _kSeenTutorial = 'has_seen_tutorial';
  static const String _kSkipHome = 'skip_home_to_game';
  static const String _kSkin = 'selected_skin_id';
  static const String _kTheme = 'selected_theme_id';
  static const String _kCustomTheme = 'custom_theme_json';
  static const String _kCustomPetName = 'custom_pet_name';
  static const String _kCustomPetB64 = 'custom_pet_image_b64';
  static const String _kCustomTreatPreset = 'custom_treat_preset';
  static const String _kCustomLifeB64 = 'custom_life_image_b64';
  static const String _kDailyStreak = 'daily_streak';
  static const String _kBestStreak = 'best_streak';
  static const String _kLastPlayedDate = 'last_played_date';
  static const String _kLastDailyDate = 'last_daily_date';
  static const String _kStreakFreezes = 'streak_freezes';
  static const String _kFlawlessWins = 'flawless_wins';
  static const String _kTotalPetsPlaced = 'total_pets_placed';
  static const String _kBestTimes = 'best_times_by_size_json';
  static const String _kHasExpert9 = 'has_expert_9_win';
  static const String _kPaws = 'cat_house_paws';
  static const String _kOwnedRoom = 'cat_house_owned';
  static const String _kEquippedRoom = 'cat_house_equipped_json';
  static const String _kLastRoomGift = 'cat_house_last_gift_date';
  static const String _kPetMood = 'cat_house_pet_mood';
  static const String _kStarBattleDone = 'star_battle_completed';
  static const String _kCleanNoHint = 'clean_no_hint_levels';
  static const String _kProfileName = 'profile_name';
  static const String _kProfileAvatarSkin = 'profile_avatar_skin';
  static const String _kProfileAvatarB64 = 'profile_avatar_b64';
  static const String _kProfileFrame = 'profile_frame';
  static const String _kSavedSessions = 'saved_level_sessions_json';
  static const String _kActivityCounts = 'activity_counts_json';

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

    final bestTimes = <int, int>{};
    final timesRaw = prefs.getString(_kBestTimes);
    if (timesRaw != null && timesRaw.isNotEmpty) {
      final decoded = jsonDecode(timesRaw) as Map<String, Object?>;
      for (final entry in decoded.entries) {
        final key = int.tryParse(entry.key);
        final val = entry.value;
        if (key != null && val is int) {
          bestTimes[key] = val;
        }
      }
    }

    final equippedRoom = <String, String>{};
    final eqRaw = prefs.getString(_kEquippedRoom);
    if (eqRaw != null && eqRaw.isNotEmpty) {
      final decoded = jsonDecode(eqRaw) as Map<String, Object?>;
      for (final e in decoded.entries) {
        if (e.value is String) equippedRoom[e.key] = e.value! as String;
      }
    }
    final starDone = (prefs.getStringList(_kStarBattleDone) ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final cleanDone = (prefs.getStringList(_kCleanNoHint) ?? const <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final activityCounts = <String, int>{};
    final actRaw = prefs.getString(_kActivityCounts);
    if (actRaw != null && actRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(actRaw) as Map<String, Object?>;
        for (final e in decoded.entries) {
          if (e.value is num) activityCounts[e.key] = (e.value! as num).toInt();
        }
      } catch (_) {}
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
      soundEnabled: prefs.getBool(_kSound) ?? true,
      musicEnabled: prefs.getBool(_kMusic) ?? true,
      sfxVolume: prefs.getDouble(_kSfxVolume) ?? 0.72,
      musicVolume: prefs.getDouble(_kMusicVolume) ?? 0.24,
      bgmMode: prefs.getString(_kBgmMode) ?? 'music_box',
      tileStyle: prefs.getString(_kTileStyle) ?? 'ceramic',
      twoStepHints: prefs.getBool(_kTwoStepHints) ?? true,
      followSystemTheme: prefs.getBool(_kFollowSystemTheme) ?? false,
      hasSeenTutorial: prefs.getBool(_kSeenTutorial) ?? false,
      skipHomeToGame: prefs.getBool(_kSkipHome) ?? false,
      selectedSkinId: prefs.getString(_kSkin) ?? 'cat',
      selectedThemeId: prefs.getString(_kTheme) ?? 'cream',
      customThemeJson: prefs.getString(_kCustomTheme),
      customPetName: prefs.getString(_kCustomPetName) ?? 'Мой питомец',
      customPetImageB64: prefs.getString(_kCustomPetB64),
      customTreatPreset: prefs.getString(_kCustomTreatPreset) ?? 'fish',
      customLifeImageB64: prefs.getString(_kCustomLifeB64),
      dailyStreak: prefs.getInt(_kDailyStreak) ?? 0,
      bestStreak: prefs.getInt(_kBestStreak) ?? 0,
      lastPlayedDate: prefs.getString(_kLastPlayedDate),
      lastDailyDate: prefs.getString(_kLastDailyDate),
      streakFreezes: prefs.getInt(_kStreakFreezes) ?? 1,
      flawlessWins: prefs.getInt(_kFlawlessWins) ?? 0,
      totalPetsPlaced: prefs.getInt(_kTotalPetsPlaced) ?? 0,
      bestTimeSecondsBySize: bestTimes,
      hasExpert9Win: prefs.getBool(_kHasExpert9) ?? false,
      paws: prefs.getInt(_kPaws) ?? 60,
      ownedRoomItems:
          (prefs.getStringList(_kOwnedRoom) ?? const <String>[]).toSet(),
      equippedRoomItems: equippedRoom,
      lastRoomGiftDate: prefs.getString(_kLastRoomGift),
      petMood: prefs.getInt(_kPetMood) ?? 70,
      starBattleCompleted: starDone,
      cleanNoHintLevels: cleanDone,
      profileName: prefs.getString(_kProfileName) ?? 'Игрок',
      profileAvatarSkinId: prefs.getString(_kProfileAvatarSkin) ?? 'cat',
      profileAvatarB64: prefs.getString(_kProfileAvatarB64),
      profileFrameId: prefs.getString(_kProfileFrame) ?? 'gold',
      savedSessionsJson: prefs.getString(_kSavedSessions),
      activityCounts: activityCounts,
    );
  }

  Future<void> saveProgress({
    required Set<int> completedLevels,
    required Map<int, int> bestScores,
    required int totalScore,
    required int lastLevelId,
    required int dailyStreak,
    required int bestStreak,
    String? lastPlayedDate,
    String? lastDailyDate,
    int? streakFreezes,
    int? flawlessWins,
    int? totalPetsPlaced,
    Map<int, int>? bestTimeSecondsBySize,
    bool? hasExpert9Win,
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
    await prefs.setInt(_kDailyStreak, dailyStreak);
    await prefs.setInt(_kBestStreak, bestStreak);
    if (lastPlayedDate != null) {
      await prefs.setString(_kLastPlayedDate, lastPlayedDate);
    }
    if (lastDailyDate != null) {
      await prefs.setString(_kLastDailyDate, lastDailyDate);
    }
    if (streakFreezes != null) {
      await prefs.setInt(_kStreakFreezes, streakFreezes);
    }
    if (flawlessWins != null) {
      await prefs.setInt(_kFlawlessWins, flawlessWins);
    }
    if (totalPetsPlaced != null) {
      await prefs.setInt(_kTotalPetsPlaced, totalPetsPlaced);
    }
    if (bestTimeSecondsBySize != null) {
      await prefs.setString(
        _kBestTimes,
        jsonEncode(<String, int>{
          for (final e in bestTimeSecondsBySize.entries) '${e.key}': e.value,
        }),
      );
    }
    if (hasExpert9Win != null) {
      await prefs.setBool(_kHasExpert9, hasExpert9Win);
    }
  }

  Future<void> saveProfile({
    required String profileName,
    required String profileAvatarSkinId,
    String? profileAvatarB64,
    required String profileFrameId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfileName, profileName);
    await prefs.setString(_kProfileAvatarSkin, profileAvatarSkinId);
    await prefs.setString(_kProfileFrame, profileFrameId);
    if (profileAvatarB64 != null) {
      await prefs.setString(_kProfileAvatarB64, profileAvatarB64);
    } else {
      await prefs.remove(_kProfileAvatarB64);
    }
  }

  Future<void> saveSettings({
    required bool autoCrossEnabled,
    required bool softMode,
    required bool showRules,
    required bool hapticsEnabled,
    required bool soundEnabled,
    required bool musicEnabled,
    required double sfxVolume,
    required double musicVolume,
    required bool twoStepHints,
    required bool followSystemTheme,
    required bool hasSeenTutorial,
    required bool skipHomeToGame,
    required String selectedSkinId,
    required String selectedThemeId,
    String? customThemeJson,
    String? customPetName,
    String? customPetImageB64,
    String? customTreatPreset,
    String? customLifeImageB64,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoCross, autoCrossEnabled);
    await prefs.setBool(_kSoftMode, softMode);
    await prefs.setBool(_kShowRules, showRules);
    await prefs.setBool(_kHaptics, hapticsEnabled);
    await prefs.setBool(_kSound, soundEnabled);
    await prefs.setBool(_kMusic, musicEnabled);
    await prefs.setDouble(_kSfxVolume, sfxVolume);
    await prefs.setDouble(_kMusicVolume, musicVolume);
    await prefs.setBool(_kTwoStepHints, twoStepHints);
    await prefs.setBool(_kFollowSystemTheme, followSystemTheme);
    await prefs.setBool(_kSeenTutorial, hasSeenTutorial);
    await prefs.setBool(_kSkipHome, skipHomeToGame);
    await prefs.setString(_kSkin, selectedSkinId);
    await prefs.setString(_kTheme, selectedThemeId);
    if (customThemeJson != null) {
      await prefs.setString(_kCustomTheme, customThemeJson);
    }
    if (customPetName != null) {
      await prefs.setString(_kCustomPetName, customPetName);
    }
    if (customPetImageB64 != null) {
      await prefs.setString(_kCustomPetB64, customPetImageB64);
    }
    if (customTreatPreset != null) {
      await prefs.setString(_kCustomTreatPreset, customTreatPreset);
    }
    if (customLifeImageB64 != null) {
      await prefs.setString(_kCustomLifeB64, customLifeImageB64);
    } else {
      await prefs.remove(_kCustomLifeB64);
    }
  }

  Future<void> saveCatHouse({
    required int paws,
    required Set<String> ownedItems,
    required Map<String, String> equippedItems,
    String? lastGiftDate,
    required int petMood,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kPaws, paws);
    await prefs.setStringList(_kOwnedRoom, ownedItems.toList(growable: false));
    await prefs.setString(_kEquippedRoom, jsonEncode(equippedItems));
    await prefs.setInt(_kPetMood, petMood);
    if (lastGiftDate != null) {
      await prefs.setString(_kLastRoomGift, lastGiftDate);
    }
  }

  Future<void> saveStarBattleCompleted(Set<int> completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kStarBattleDone,
      completed.map((e) => '$e').toList(growable: false),
    );
  }

  Future<void> saveCleanNoHintLevels(Set<int> levels) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCleanNoHint,
      levels.map((e) => '$e').toList(growable: false),
    );
  }

  Future<void> saveBgmMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBgmMode, mode);
  }

  Future<void> saveTileStyle(String style) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTileStyle, style);
  }

  Future<void> saveSessionsJson(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSavedSessions, json);
  }

  Future<void> saveActivityCounts(Map<String, int> counts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kActivityCounts, jsonEncode(counts));
  }

  Future<void> resetProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCompleted);
    await prefs.remove(_kBestScores);
    await prefs.remove(_kTotalScore);
    await prefs.remove(_kLastLevel);
    await prefs.remove(_kSavedSessions);
    await prefs.remove(_kLastDailyDate);
  }
}
