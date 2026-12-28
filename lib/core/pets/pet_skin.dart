/// Visual theme for puzzle pieces, silhouettes, rules, and lives.
class PetSkin {
  const PetSkin({
    required this.id,
    required this.displayName,
    required this.lifeLabel,
    required this.headAsset,
    required this.silhouetteAsset,
    required this.lifeActiveAsset,
    required this.lifeEmptyAsset,
    required this.ruleOnePerColor,
    required this.ruleOnePerLine,
    required this.ruleNoTouching,
  });

  final String id;
  final String displayName;
  final String lifeLabel;
  final String headAsset;
  final String silhouetteAsset;
  final String lifeActiveAsset;
  final String lifeEmptyAsset;
  final String ruleOnePerColor;
  final String ruleOnePerLine;
  final String ruleNoTouching;
}

/// Built-in collectible pet skin catalog.
class PetSkins {
  const PetSkins._();

  static const PetSkin cat = PetSkin(
    id: 'cat',
    displayName: 'Котик',
    lifeLabel: 'рыбки',
    headAsset: 'assets/icons/cat_head.svg',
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
    headAsset: 'assets/icons/ginger_cat_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 котик на\nцвет',
    ruleOnePerLine: '1 котик на\nстроку и\nстолбец',
    ruleNoTouching: 'Котики не\nмогут\nкасаться',
  );

  static const PetSkin corgi = PetSkin(
    id: 'corgi',
    displayName: 'Корги',
    lifeLabel: 'косточки',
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
    headAsset: 'assets/icons/bunny_head.svg',
    silhouetteAsset: 'assets/icons/bunny_silhouette.svg',
    lifeActiveAsset: 'assets/icons/carrot_life.svg',
    lifeEmptyAsset: 'assets/icons/carrot_life_empty.svg',
    ruleOnePerColor: '1 кролик на\nцвет',
    ruleOnePerLine: '1 кролик на\nстроку и\nстолбец',
    ruleNoTouching: 'Кролики не\nмогут\nкасаться',
  );

  static const List<PetSkin> all = <PetSkin>[cat, gingerCat, corgi, bunny];

  static PetSkin byId(String id) {
    return all.firstWhere((skin) => skin.id == id, orElse: () => cat);
  }
}
