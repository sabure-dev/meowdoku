import 'dart:typed_data';

/// Ready-made treat/life icon presets usable with custom uploaded pets.
enum TreatPreset {
  fish(
    label: 'Рыбки',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    activeAsset: 'assets/icons/fish_life.svg',
    emptyAsset: 'assets/icons/fish_life_empty.svg',
  ),
  bone(
    label: 'Косточки',
    lifeLabel: 'косточки',
    emptyTitle: 'Косточки закончились',
    refillLabel: 'Продолжить (+3 косточки)',
    activeAsset: 'assets/icons/bone_life.svg',
    emptyAsset: 'assets/icons/bone_life_empty.svg',
  ),
  carrot(
    label: 'Морковки',
    lifeLabel: 'морковки',
    emptyTitle: 'Морковки закончились',
    refillLabel: 'Продолжить (+3 морковки)',
    activeAsset: 'assets/icons/carrot_life.svg',
    emptyAsset: 'assets/icons/carrot_life_empty.svg',
  ),
  heart(
    label: 'Сердечки',
    lifeLabel: 'сердечки',
    emptyTitle: 'Сердечки закончились',
    refillLabel: 'Продолжить (+3 сердечка)',
    activeAsset: 'assets/icons/heart_life.svg',
    emptyAsset: 'assets/icons/heart_life_empty.svg',
  );

  const TreatPreset({
    required this.label,
    required this.lifeLabel,
    required this.emptyTitle,
    required this.refillLabel,
    required this.activeAsset,
    required this.emptyAsset,
  });

  final String label;
  final String lifeLabel;
  final String emptyTitle;
  final String refillLabel;
  final String activeAsset;
  final String emptyAsset;

  static TreatPreset byName(String name) {
    return TreatPreset.values.firstWhere(
      (p) => p.name == name,
      orElse: () => TreatPreset.fish,
    );
  }
}

/// Visual theme for puzzle pieces, silhouettes, rules, and lives.
class PetSkin {
  const PetSkin({
    required this.id,
    required this.displayName,
    required this.lifeLabel,
    required this.emptyTitle,
    required this.refillLabel,
    required this.headAsset,
    this.boardHeadAsset,
    required this.silhouetteAsset,
    required this.lifeActiveAsset,
    required this.lifeEmptyAsset,
    required this.ruleOnePerColor,
    required this.ruleOnePerLine,
    required this.ruleNoTouching,
    this.customHeadBytes,
    this.customLifeBytes,
    this.isRandomMix = false,
  });

  final String id;
  final String displayName;
  final String lifeLabel;
  final String emptyTitle;
  final String refillLabel;
  final String headAsset;
  /// Optional cropped head-only asset used inside puzzle board tiles while
  /// keeping the full bust portrait in menus, tracker, and Cat House.
  final String? boardHeadAsset;
  final String silhouetteAsset;
  final String lifeActiveAsset;
  final String lifeEmptyAsset;
  final String ruleOnePerColor;
  final String ruleOnePerLine;
  final String ruleNoTouching;
  final Uint8List? customHeadBytes;
  final Uint8List? customLifeBytes;
  final bool isRandomMix;

  bool get hasCustomHead => customHeadBytes != null && customHeadBytes!.isNotEmpty;
  bool get hasCustomLife => customLifeBytes != null && customLifeBytes!.isNotEmpty;
  String get effectiveBoardHeadAsset => boardHeadAsset ?? headAsset;
}

/// Built-in collectible pet skin catalog and factory for custom photo skins.
class PetSkins {
  const PetSkins._();

  static const PetSkin cat = PetSkin(
    id: 'cat',
    displayName: 'Котик',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    headAsset: 'assets/icons/cat_tuxedo.png',
    boardHeadAsset: 'assets/icons/cat_tuxedo_head.png',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 кошка на\nцвет',
    ruleOnePerLine: '1 кошка на\nстроку и\nстолбец',
    ruleNoTouching: 'Кошки не\nмогут\nкасаться',
  );

  static const PetSkin gingerCat = PetSkin(
    id: 'ginger_cat',
    displayName: 'Рыжик',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    headAsset: 'assets/icons/cat_apricot.png',
    boardHeadAsset: 'assets/icons/cat_apricot_head.png',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 котик на\nцвет',
    ruleOnePerLine: '1 котик на\nстроку и\nстолбец',
    ruleNoTouching: 'Котики не\nмогут\nкасаться',
  );

  static const PetSkin calico = PetSkin(
    id: 'calico',
    displayName: 'Трёхцветная',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    headAsset: 'assets/icons/cat_calico.png',
    boardHeadAsset: 'assets/icons/cat_calico_head.png',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 кошечка\nна цвет',
    ruleOnePerLine: '1 кошечка\nна строку и\nстолбец',
    ruleNoTouching: 'Кошечки не\nмогут\nкасаться',
  );

  static const PetSkin british = PetSkin(
    id: 'british',
    displayName: 'Британец',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    headAsset: 'assets/icons/cat_british.png',
    boardHeadAsset: 'assets/icons/cat_british_head.png',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 британец\nна цвет',
    ruleOnePerLine: '1 британец\nна строку и\nстолбец',
    ruleNoTouching: 'Британцы не\nмогут\nкасаться',
  );

  static const PetSkin corgi = PetSkin(
    id: 'corgi',
    displayName: 'Корги',
    lifeLabel: 'косточки',
    emptyTitle: 'Косточки закончились',
    refillLabel: 'Продолжить (+3 косточки)',
    headAsset: 'assets/icons/corgi_head.svg',
    silhouetteAsset: 'assets/icons/corgi_silhouette.svg',
    lifeActiveAsset: 'assets/icons/bone_life.svg',
    lifeEmptyAsset: 'assets/icons/bone_life_empty.svg',
    ruleOnePerColor: '1 корги на\nцвет',
    ruleOnePerLine: '1 корги на\nстроку и\nстолбец',
    ruleNoTouching: 'Корги не\nмогут\nкасаться',
  );

  static const PetSkin bunny = PetSkin(
    id: 'bunny',
    displayName: 'Кролик',
    lifeLabel: 'морковки',
    emptyTitle: 'Морковки закончились',
    refillLabel: 'Продолжить (+3 морковки)',
    headAsset: 'assets/icons/bunny_head.svg',
    silhouetteAsset: 'assets/icons/bunny_silhouette.svg',
    lifeActiveAsset: 'assets/icons/carrot_life.svg',
    lifeEmptyAsset: 'assets/icons/carrot_life_empty.svg',
    ruleOnePerColor: '1 кролик на\nцвет',
    ruleOnePerLine: '1 кролик на\nстроку и\nстолбец',
    ruleNoTouching: 'Кролики не\nмогут\nкасаться',
  );

  static const PetSkin capybara = PetSkin(
    id: 'capybara',
    displayName: 'Капибара',
    lifeLabel: 'сердечки',
    emptyTitle: 'Сердечки закончились',
    refillLabel: 'Продолжить (+3 сердечка)',
    headAsset: 'assets/icons/capybara_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/heart_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 капибара\nна цвет',
    ruleOnePerLine: '1 капибара\nна строку и\nстолбец',
    ruleNoTouching: 'Капибары не\nмогут\nкасаться',
  );

  static const PetSkin fox = PetSkin(
    id: 'fox',
    displayName: 'Лисичка',
    lifeLabel: 'сердечки',
    emptyTitle: 'Сердечки закончились',
    refillLabel: 'Продолжить (+3 сердечка)',
    headAsset: 'assets/icons/fox_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/heart_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 лисичка\nна цвет',
    ruleOnePerLine: '1 лисичка\nна строку и\nстолбец',
    ruleNoTouching: 'Лисички не\nмогут\nкасаться',
  );

  static const PetSkin panda = PetSkin(
    id: 'panda',
    displayName: 'Панда',
    lifeLabel: 'сердечки',
    emptyTitle: 'Сердечки закончились',
    refillLabel: 'Продолжить (+3 сердечка)',
    headAsset: 'assets/icons/panda_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/heart_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 панда на\nцвет',
    ruleOnePerLine: '1 панда на\nстроку и\nстолбец',
    ruleNoTouching: 'Панды не\nмогут\nкасаться',
  );

  static const PetSkin owl = PetSkin(
    id: 'owl',
    displayName: 'Сова',
    lifeLabel: 'сердечки',
    emptyTitle: 'Сердечки закончились',
    refillLabel: 'Продолжить (+3 сердечка)',
    headAsset: 'assets/icons/owl_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/heart_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 сова на\nцвет',
    ruleOnePerLine: '1 сова на\nстроку и\nстолбец',
    ruleNoTouching: 'Совы не\nмогут\nкасаться',
  );

  /// Hand-drawn watercolor cat skins used in the random mix mode.
  static const List<PetSkin> handDrawnCats = <PetSkin>[
    cat,
    gingerCat,
    calico,
    british,
  ];

  /// Special board mode that places a random hand-drawn cat on each cell
  /// without ever repeating the same cat twice in a row.
  static const PetSkin randomCats = PetSkin(
    id: 'random_cats',
    displayName: 'Микс котиков',
    lifeLabel: 'рыбки',
    emptyTitle: 'Рыбки закончились',
    refillLabel: 'Продолжить (+3 рыбки)',
    headAsset: 'assets/icons/cat_tuxedo.png',
    boardHeadAsset: 'assets/icons/cat_tuxedo_head.png',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 котик на\nцвет',
    ruleOnePerLine: '1 котик на\nстроку и\nстолбец',
    ruleNoTouching: 'Котики не\nмогут\nкасаться',
    isRandomMix: true,
  );

  static const List<PetSkin> all = <PetSkin>[
    cat,
    gingerCat,
    calico,
    british,
    corgi,
    bunny,
    capybara,
    fox,
    panda,
    owl,
  ];

  static PetSkin buildCustom({
    required String name,
    required Uint8List? headBytes,
    required TreatPreset treatPreset,
    Uint8List? customLifeBytes,
  }) {
    final hasCustomLife = customLifeBytes != null && customLifeBytes.isNotEmpty;
    final cleanName = name.trim().isEmpty ? 'Мой питомец' : name.trim();
    return PetSkin(
      id: 'custom',
      displayName: cleanName,
      lifeLabel: hasCustomLife ? 'вкусняшки' : treatPreset.lifeLabel,
      emptyTitle: hasCustomLife
          ? 'Вкусняшки закончились'
          : treatPreset.emptyTitle,
      refillLabel: hasCustomLife
          ? 'Продолжить (+3 вкусняшки)'
          : treatPreset.refillLabel,
      headAsset: cat.headAsset,
      silhouetteAsset: cat.silhouetteAsset,
      lifeActiveAsset: treatPreset.activeAsset,
      lifeEmptyAsset: treatPreset.emptyAsset,
      ruleOnePerColor: '1 питомец на\nцвет',
      ruleOnePerLine: '1 питомец на\nстроку и\nстолбец',
      ruleNoTouching: 'Питомцы не\nмогут\nкасаться',
      customHeadBytes: headBytes,
      customLifeBytes: customLifeBytes,
    );
  }

  static PetSkin byId(String id, {PetSkin? customSkin}) {
    if (id == 'random_cats') return randomCats;
    if (id == 'custom' && customSkin != null) return customSkin;
    return all.firstWhere((skin) => skin.id == id, orElse: () => cat);
  }
}
