import 'dart:ui' show Color;

enum RaidRarity { common, rare, epic }

extension RaidRarityInfo on RaidRarity {
  String get label => switch (this) {
    RaidRarity.common => 'Обычный',
    RaidRarity.rare => 'Редкий',
    RaidRarity.epic => 'Эпический',
  };

  Color get color => switch (this) {
    RaidRarity.common => const Color(0xFF9C897B),
    RaidRarity.rare => const Color(0xFF4A8FD6),
    RaidRarity.epic => const Color(0xFFE09F1F),
  };

  Color get bg => switch (this) {
    RaidRarity.common => const Color(0xFFF3EEE8),
    RaidRarity.rare => const Color(0xFFE8F2FC),
    RaidRarity.epic => const Color(0xFFFFF5D9),
  };
}

class RaidHero {
  const RaidHero({
    required this.id,
    required this.name,
    required this.role,
    required this.skillTitle,
    required this.skillDesc,
    required this.asset,
    required this.rarity,
    required this.baseAttack,
    required this.accent,
  });

  final String id;
  final String name;
  final String role;
  final String skillTitle;
  final String skillDesc;
  final String asset;
  final RaidRarity rarity;
  final int baseAttack;
  final Color accent;
}

class RaidBoss {
  const RaidBoss({
    required this.id,
    required this.name,
    required this.title,
    required this.quip,
    required this.boardSize,
    required this.maxHp,
    required this.bgTop,
    required this.bgBottom,
  });

  final String id;
  final String name;
  final String title;
  final String quip;
  final int boardSize;
  final int maxHp;
  final Color bgTop;
  final Color bgBottom;
}

class RaidCatalog {
  const RaidCatalog._();

  /// Uses ONLY the 4 house watercolor cats so rare visitors stay exclusive
  /// to the Cat House!
  static const List<RaidHero> heroes = <RaidHero>[
    RaidHero(
      id: 'tuxedo',
      name: 'Котик',
      role: 'Разбойник',
      skillTitle: 'Коготь',
      skillDesc: 'Шанс двойного крит-удара при серии',
      asset: 'assets/icons/cat_tuxedo.png',
      rarity: RaidRarity.common,
      baseAttack: 26,
      accent: Color(0xFF5D536B),
    ),
    RaidHero(
      id: 'apricot',
      name: 'Рыжик',
      role: 'Боец',
      skillTitle: 'Огненный тыгыдык',
      skillDesc: '+40% урона при комбо ×2 и выше',
      asset: 'assets/icons/cat_apricot.png',
      rarity: RaidRarity.rare,
      baseAttack: 30,
      accent: Color(0xFFE07A3C),
    ),
    RaidHero(
      id: 'calico',
      name: 'Трёхцветная',
      role: 'Лекарь',
      skillTitle: 'Мур-хил',
      skillDesc: 'Лечит +1 🐟 при закрытии цвета',
      asset: 'assets/icons/cat_calico.png',
      rarity: RaidRarity.rare,
      baseAttack: 24,
      accent: Color(0xFFD86B84),
    ),
    RaidHero(
      id: 'british',
      name: 'Британец',
      role: 'Защитник',
      skillTitle: 'Щит-пузик',
      skillDesc: 'Блокирует первую ошибку в бою',
      asset: 'assets/icons/cat_british.png',
      rarity: RaidRarity.epic,
      baseAttack: 28,
      accent: Color(0xFF5C7FA3),
    ),
  ];

  static const List<RaidBoss> bosses = <RaidBoss>[
    RaidBoss(
      id: 'vacuum',
      name: 'Жужжик',
      title: 'Злой Пылесос',
      quip: 'Вжжж! Я спрячу все фантики!',
      boardSize: 5,
      maxHp: 180,
      bgTop: Color(0xFFE8F1FA),
      bgBottom: Color(0xFFD5E4F4),
    ),
    RaidBoss(
      id: 'yarn_golem',
      name: 'Пухляш',
      title: 'Клубочный Голем',
      quip: 'Запутаю твой диван в узелки!',
      boardSize: 6,
      maxHp: 260,
      bgTop: Color(0xFFFDECF1),
      bgBottom: Color(0xFFF6D9E3),
    ),
    RaidBoss(
      id: 'box_king',
      name: 'Картоныч',
      title: 'Король Коробок',
      quip: 'Все коробки теперь мои!',
      boardSize: 7,
      maxHp: 360,
      bgTop: Color(0xFFFAF0E1),
      bgBottom: Color(0xFFEFDEC4),
    ),
  ];
}
