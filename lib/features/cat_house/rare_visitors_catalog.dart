import 'package:material_ui/material_ui.dart';

/// Rare visiting traveler cat (*Neko Atsume*-style) lured by specific weather,
/// furniture, or tree growth inside the **Кото-дом**.
class RareVisitorCat {
  const RareVisitorCat({
    required this.id,
    required this.name,
    required this.asset,
    required this.souvenir,
    required this.lureHint,
    required this.rewardPaws,
    required this.accent,
    required this.quotes,
    this.requiresWindow,
    this.requiresToy,
    this.requiresPlant,
    this.requiresRug,
    this.requiresBowl,
    this.minTreeStage = 0,
  });

  final String id;
  final String name;
  final String asset;
  final String souvenir;
  final String lureHint;
  final int rewardPaws;
  final Color accent;
  final List<String> quotes;
  final String? requiresWindow;
  final String? requiresToy;
  final String? requiresPlant;
  final String? requiresRug;
  final String? requiresBowl;
  final int minTreeStage;

  bool isAttractedBy({
    required String windowId,
    required String rugId,
    required String bowlId,
    required Set<String> toys,
    required Set<String> plants,
    required int treeStage,
  }) {
    if (requiresWindow != null && windowId != requiresWindow) return false;
    if (requiresToy != null && !toys.contains(requiresToy)) return false;
    if (requiresPlant != null && !plants.contains(requiresPlant)) return false;
    if (requiresRug != null && rugId != requiresRug) return false;
    if (requiresBowl != null && bowlId != requiresBowl) return false;
    if (treeStage < minTreeStage) return false;
    return true;
  }
}

class RareVisitorsCatalog {
  const RareVisitorsCatalog._();

  static const List<RareVisitorCat> all = <RareVisitorCat>[
    RareVisitorCat(
      id: 'manul',
      name: 'Манул',
      asset: 'assets/icons/visitor_manul.png',
      souvenir: 'Заснеженная шишка',
      lureHint: 'Зимний снегопад + Каминчик',
      rewardPaws: 25,
      accent: Color(0xFFD6A84E),
      requiresWindow: 'win_snow',
      requiresPlant: 'plant_fireplace',
      quotes: <String>[
        'Пришёл погреть щёчки у камина!',
        'В такую вьюгу только здесь уютно…',
        'Погладил? Ну ладно, так и быть.',
      ],
    ),
    RareVisitorCat(
      id: 'fisher',
      name: 'Рыбак',
      asset: 'assets/icons/visitor_fisher.png',
      souvenir: 'Деревянная рыбка',
      lureHint: 'Аквариум + Фонтанчик',
      rewardPaws: 22,
      accent: Color(0xFF5DC4E8),
      requiresToy: 'toy_aquarium',
      requiresBowl: 'bowl_fountain',
      quotes: <String>[
        'Клёв сегодня отличный — только любуюсь!',
        'Какие красивые у тебя рыбки!',
        'Принёс удачу на завтрашнюю рыбалку!',
      ],
    ),
    RareVisitorCat(
      id: 'postman',
      name: 'Почтальон',
      asset: 'assets/icons/visitor_postman.png',
      souvenir: 'Письмо с сургучом',
      lureHint: 'Любой домик (заглядывает с новостями!)',
      rewardPaws: 15,
      accent: Color(0xFF7B9EB8),
      quotes: <String>[
        'Срочная телеграмма: вы молодец!',
        'Путь был длинный, передохну на коврике.',
        'Оставил письмо с тёплым приветом!',
      ],
    ),
    RareVisitorCat(
      id: 'starry',
      name: 'Звёздный',
      asset: 'assets/icons/visitor_starry.png',
      souvenir: 'Осколок звезды',
      lureHint: 'Гирлянда + Деревце в саду (стадия 3+)',
      rewardPaws: 35,
      accent: Color(0xFF8B7AC9),
      requiresPlant: 'plant_lights',
      minTreeStage: 2,
      quotes: <String>[
        'Спустился по огонькам гирлянды…',
        'Пусть сегодня сбудется маленькое желание!',
        'Твоё деревце светится аж до звёзд!',
      ],
    ),
    RareVisitorCat(
      id: 'sakura_cat',
      name: 'Сакура',
      asset: 'assets/icons/visitor_sakura.png',
      souvenir: 'Засушенный лепесток',
      lureHint: 'Цветущая сакура + Пиалка сакура',
      rewardPaws: 28,
      accent: Color(0xFFF29BB6),
      requiresWindow: 'win_sakura',
      requiresBowl: 'bowl_sakura',
      quotes: <String>[
        'Прилетела вместе с весенним ветерком!',
        'Какое нежное молочко в этой пиалке!',
        'Поймай лепесток на удачу!',
      ],
    ),
    RareVisitorCat(
      id: 'baker',
      name: 'Пекарь',
      asset: 'assets/icons/visitor_baker.png',
      souvenir: 'Мини-круассан',
      lureHint: 'Каминчик или Тёплый закат (принёс выпечку!)',
      rewardPaws: 20,
      accent: Color(0xFFE09F5A),
      requiresWindow: 'win_sunset',
      quotes: <String>[
        'Пахнет корицей и тёплым солнышком!',
        'Испёк свежий круассан для всех котиков!',
        'У тебя тут как в лучшей кофейне!',
      ],
    ),
    RareVisitorCat(
      id: 'siamese',
      name: 'Сиамский принц',
      asset: 'assets/icons/visitor_siamese.png',
      souvenir: 'Бархатный бантик',
      lureHint: 'Королевский пуфик или Выросшее дерево (4 стадия!)',
      rewardPaws: 40,
      accent: Color(0xFFB35D73),
      minTreeStage: 3,
      quotes: <String>[
        'Ваш сад поистине королевского масштаба!',
        'Позволю погладить себя дважды.',
        'Ветви вашего дерева — лучший трон!',
      ],
    ),
  ];

  static RareVisitorCat? byId(String id) {
    for (final v in all) {
      if (v.id == id) return v;
    }
    return null;
  }
}
