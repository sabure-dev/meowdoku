import 'package:material_ui/material_ui.dart';

/// Milestone achievement shown in Profile and used to unlock bonus pets/freezes.
class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.unlockSkinId,
    this.rewardLabel,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String? unlockSkinId;
  final String? rewardLabel;
}

/// Snapshot of player stats evaluated against [Achievements.all].
class PlayerStatsSnapshot {
  const PlayerStatsSnapshot({
    required this.completedCount,
    required this.flawlessCount,
    required this.bestStreak,
    required this.totalPetsPlaced,
    required this.hasExpert9Win,
    required this.hasDailyWin,
  });

  final int completedCount;
  final int flawlessCount;
  final int bestStreak;
  final int totalPetsPlaced;
  final bool hasExpert9Win;
  final bool hasDailyWin;
}

/// Static catalog of Meowdoku achievements and unlock rules.
class Achievements {
  const Achievements._();

  static const List<AchievementDef> all = <AchievementDef>[
    AchievementDef(
      id: 'first_win',
      title: 'Первый шаг',
      description: 'Пройти 1 уровень',
      icon: Icons.star_rounded,
      color: Color(0xFFDE9537),
    ),
    AchievementDef(
      id: 'clean_1',
      title: 'Без промаха',
      description: 'Пройти уровень без ошибок',
      icon: Icons.verified_rounded,
      color: Color(0xFF4FA29A),
    ),
    AchievementDef(
      id: 'streak_3',
      title: 'Тёплая серия',
      description: '3 дня подряд в игре',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFFF7A18),
      unlockSkinId: 'fox',
      rewardLabel: 'Лисичка',
    ),
    AchievementDef(
      id: 'clean_5',
      title: 'Ювелирная логика',
      description: '5 уровней без ошибок',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFF7959AE),
      unlockSkinId: 'panda',
      rewardLabel: 'Панда',
    ),
    AchievementDef(
      id: 'levels_10',
      title: 'Любитель',
      description: 'Пройти 10 уровней',
      icon: Icons.pets_rounded,
      color: Color(0xFF9D6E54),
      unlockSkinId: 'capybara',
      rewardLabel: 'Капибара',
    ),
    AchievementDef(
      id: 'streak_7',
      title: 'Неделя вместе',
      description: '7 дней подряд',
      icon: Icons.ac_unit_rounded,
      color: Color(0xFF4EA6E8),
      rewardLabel: '+1 заморозка',
    ),
    AchievementDef(
      id: 'levels_25',
      title: 'Мастер лапок',
      description: 'Пройти 25 уровней',
      icon: Icons.military_tech_rounded,
      color: Color(0xFF8A644D),
      unlockSkinId: 'owl',
      rewardLabel: 'Сова',
    ),
    AchievementDef(
      id: 'expert_9',
      title: 'Гроссмейстер',
      description: 'Пройти уровень 9×9',
      icon: Icons.grid_on_rounded,
      color: Color(0xFFBA65A6),
    ),
    AchievementDef(
      id: 'daily_1',
      title: 'День за днём',
      description: 'Пройти ежедневный челлендж',
      icon: Icons.today_rounded,
      color: Color(0xFF69A866),
    ),
    AchievementDef(
      id: 'pets_100',
      title: 'Приют питомцев',
      description: 'Поставить 100 питомцев',
      icon: Icons.favorite_rounded,
      color: Color(0xFFE77D6B),
    ),
  ];

  static bool isUnlocked(String id, PlayerStatsSnapshot s) => switch (id) {
    'first_win' => s.completedCount >= 1,
    'clean_1' => s.flawlessCount >= 1,
    'streak_3' => s.bestStreak >= 3,
    'clean_5' => s.flawlessCount >= 5,
    'levels_10' => s.completedCount >= 10,
    'streak_7' => s.bestStreak >= 7,
    'levels_25' => s.completedCount >= 25,
    'expert_9' => s.hasExpert9Win,
    'daily_1' => s.hasDailyWin,
    'pets_100' => s.totalPetsPlaced >= 100,
    _ => false,
  };

  /// Returns true if [skinId] is currently unlocked for the player.
  static bool isSkinUnlocked(String skinId, PlayerStatsSnapshot s) {
    for (final def in all) {
      if (def.unlockSkinId == skinId) {
        return isUnlocked(def.id, s);
      }
    }
    return true;
  }

  /// Human-readable requirement label for a locked pet skin.
  static String? unlockHintForSkin(String skinId) {
    for (final def in all) {
      if (def.unlockSkinId == skinId) return def.description;
    }
    return null;
  }
}
