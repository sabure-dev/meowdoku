/// Visual theme for puzzle pieces and lives.
///
/// Allows players to swap between collectible pets (cats, dogs, etc.)
/// without changing board logic or rule widgets.
class PetSkin {
  const PetSkin({
    required this.id,
    required this.displayName,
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
  final String headAsset;
  final String silhouetteAsset;
  final String lifeActiveAsset;
  final String lifeEmptyAsset;
  final String ruleOnePerColor;
  final String ruleOnePerLine;
  final String ruleNoTouching;
}

/// Built-in pet skin catalog.
class PetSkins {
  const PetSkins._();

  static const PetSkin cat = PetSkin(
    id: 'cat',
    displayName: 'Котик',
    headAsset: 'assets/icons/cat_head.svg',
    silhouetteAsset: 'assets/icons/cat_silhouette.svg',
    lifeActiveAsset: 'assets/icons/fish_life.svg',
    lifeEmptyAsset: 'assets/icons/fish_life_empty.svg',
    ruleOnePerColor: '1 кошка на\nцвет',
    ruleOnePerLine: '1 кошка на\nстроку и\nстолбец',
    ruleNoTouching: 'Кошки не\nмогут\nкасаться',
  );

  static const List<PetSkin> all = <PetSkin>[cat];

  static PetSkin byId(String id) {
    return all.firstWhere((skin) => skin.id == id, orElse: () => cat);
  }
}
