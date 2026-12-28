import 'package:material_ui/material_ui.dart';

/// Furniture & decor slots inside the interactive **Кото-дом**.
enum RoomSlot {
  window('Окно', Icons.window_rounded),
  rug('Коврик', Icons.layers_rounded),
  bed('Лежанка', Icons.bed_rounded),
  toy('Игрушка', Icons.toys_rounded),
  plant('Уют', Icons.local_florist_rounded),
  bowl('Мисочка', Icons.rice_bowl_rounded);

  const RoomSlot(this.labelRu, this.icon);

  final String labelRu;
  final IconData icon;
}

/// Single buyable/equippable cozy room item.
class RoomItem {
  const RoomItem({
    required this.id,
    required this.slot,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.swatch,
    this.isDefault = false,
  });

  final String id;
  final RoomSlot slot;
  final String name;
  final String subtitle;
  final int price;
  final Color swatch;
  final bool isDefault;
}

/// Complete hand-crafted decor catalog for **Кото-дом**.
class CatHouseCatalog {
  const CatHouseCatalog._();

  static const List<RoomItem> all = <RoomItem>[
    // --- WINDOW / WEATHER ---
    RoomItem(
      id: 'win_sunny',
      slot: RoomSlot.window,
      name: 'Солнечный день',
      subtitle: 'Тёплый свет и облака',
      price: 0,
      swatch: Color(0xFF9AD9FA),
      isDefault: true,
    ),
    RoomItem(
      id: 'win_sunset',
      slot: RoomSlot.window,
      name: 'Тёплый закат',
      subtitle: 'Персиковые лучи',
      price: 40,
      swatch: Color(0xFFFFA573),
    ),
    RoomItem(
      id: 'win_night',
      slot: RoomSlot.window,
      name: 'Звёздная ночь',
      subtitle: 'Луна и звёздочки',
      price: 60,
      swatch: Color(0xFF39447A),
    ),
    RoomItem(
      id: 'win_snow',
      slot: RoomSlot.window,
      name: 'Зимний снегопад',
      subtitle: 'Живой снег за стеклом',
      price: 90,
      swatch: Color(0xFFBBDDF2),
    ),
    RoomItem(
      id: 'win_rain',
      slot: RoomSlot.window,
      name: 'Уютный дождик',
      subtitle: 'Капли на стекле',
      price: 90,
      swatch: Color(0xFF7B9EB8),
    ),
    RoomItem(
      id: 'win_sakura',
      slot: RoomSlot.window,
      name: 'Цветущая сакура',
      subtitle: 'Лепестки за окном',
      price: 110,
      swatch: Color(0xFFF6B7C9),
    ),

    // --- RUG ---
    RoomItem(
      id: 'rug_cream',
      slot: RoomSlot.rug,
      name: 'Кремовый плед',
      subtitle: 'Классический вязаный',
      price: 0,
      swatch: Color(0xFFF0DFCE),
      isDefault: true,
    ),
    RoomItem(
      id: 'rug_pink',
      slot: RoomSlot.rug,
      name: 'Розовый круглый',
      subtitle: 'Мягкий с бахромой',
      price: 35,
      swatch: Color(0xFFF5B7CB),
    ),
    RoomItem(
      id: 'rug_meadow',
      slot: RoomSlot.rug,
      name: 'Лужайка',
      subtitle: 'Зелёная травка',
      price: 55,
      swatch: Color(0xFF9CD18E),
    ),
    RoomItem(
      id: 'rug_cloud',
      slot: RoomSlot.rug,
      name: 'Пушистое облако',
      subtitle: 'Белоснежный коврик',
      price: 80,
      swatch: Color(0xFFEAF3FF),
    ),
    RoomItem(
      id: 'rug_patchwork',
      slot: RoomSlot.rug,
      name: 'Лоскутный',
      subtitle: 'Тёплая мозаика',
      price: 110,
      swatch: Color(0xFFE8A45D),
    ),
    RoomItem(
      id: 'rug_tartan',
      slot: RoomSlot.rug,
      name: 'Клетчатый плед',
      subtitle: 'Уютная карамель',
      price: 95,
      swatch: Color(0xFFC97A63),
    ),

    // --- BED ---
    RoomItem(
      id: 'bed_box',
      slot: RoomSlot.bed,
      name: 'Коробка',
      subtitle: 'Лучший друг котика',
      price: 0,
      swatch: Color(0xFFD1A475),
      isDefault: true,
    ),
    RoomItem(
      id: 'bed_pillow',
      slot: RoomSlot.bed,
      name: 'Мягкая подушка',
      subtitle: 'Лавандовый бархат',
      price: 45,
      swatch: Color(0xFFC3A6E3),
    ),
    RoomItem(
      id: 'bed_basket',
      slot: RoomSlot.bed,
      name: 'Плетёная корзинка',
      subtitle: 'С тёплым пледом',
      price: 75,
      swatch: Color(0xFFC89B6B),
    ),
    RoomItem(
      id: 'bed_royal',
      slot: RoomSlot.bed,
      name: 'Королевский пуфик',
      subtitle: 'С золотой кисточкой',
      price: 130,
      swatch: Color(0xFFD86C8C),
    ),
    RoomItem(
      id: 'bed_tent',
      slot: RoomSlot.bed,
      name: 'Вигвам-домик',
      subtitle: 'Уютная палатка',
      price: 145,
      swatch: Color(0xFFE8CEAF),
    ),

    // --- TOY ---
    RoomItem(
      id: 'toy_yarn',
      slot: RoomSlot.toy,
      name: 'Клубочек',
      subtitle: 'Катится от нажатия',
      price: 0,
      swatch: Color(0xFFE87E9C),
      isDefault: true,
    ),
    RoomItem(
      id: 'toy_tower',
      slot: RoomSlot.toy,
      name: 'Когтеточка-домик',
      subtitle: 'С мягкой площадкой',
      price: 70,
      swatch: Color(0xFFD4B596),
    ),
    RoomItem(
      id: 'toy_aquarium',
      slot: RoomSlot.toy,
      name: 'Аквариум с рыбками',
      subtitle: 'Живые рыбки и пузырьки',
      price: 110,
      swatch: Color(0xFF5DC4E8),
    ),
    RoomItem(
      id: 'toy_stars',
      slot: RoomSlot.toy,
      name: 'Подвесные звёзды',
      subtitle: 'Колышутся под потолком',
      price: 95,
      swatch: Color(0xFFF2CC5A),
    ),
    RoomItem(
      id: 'toy_butterfly',
      slot: RoomSlot.toy,
      name: 'Живая бабочка',
      subtitle: 'Порхает по комнате',
      price: 85,
      swatch: Color(0xFFA799E0),
    ),
    RoomItem(
      id: 'toy_mouse',
      slot: RoomSlot.toy,
      name: 'Заводная мышка',
      subtitle: 'Бегает по полу',
      price: 65,
      swatch: Color(0xFFB5A9A2),
    ),

    // --- PLANT / COZY WALL ---
    RoomItem(
      id: 'plant_none',
      slot: RoomSlot.plant,
      name: 'Минимализм',
      subtitle: 'Чистый уголок',
      price: 0,
      swatch: Color(0xFFE6DCD2),
      isDefault: true,
    ),
    RoomItem(
      id: 'plant_cactus',
      slot: RoomSlot.plant,
      name: 'Мини-кактус',
      subtitle: 'С маленьким цветочком',
      price: 30,
      swatch: Color(0xFF77BD74),
    ),
    RoomItem(
      id: 'plant_monstera',
      slot: RoomSlot.plant,
      name: 'Монстера',
      subtitle: 'Большой горшок',
      price: 60,
      swatch: Color(0xFF4C9A63),
    ),
    RoomItem(
      id: 'plant_lights',
      slot: RoomSlot.plant,
      name: 'Гирлянда',
      subtitle: 'Тёплые огоньки',
      price: 85,
      swatch: Color(0xFFFFD873),
    ),
    RoomItem(
      id: 'plant_arch',
      slot: RoomSlot.plant,
      name: 'Цветочная полка',
      subtitle: 'С книжками и плющом',
      price: 100,
      swatch: Color(0xFFEAA0B5),
    ),
    RoomItem(
      id: 'plant_fireplace',
      slot: RoomSlot.plant,
      name: 'Каминчик',
      subtitle: 'Живой тёплый огонёк',
      price: 150,
      swatch: Color(0xFFE07A48),
    ),

    // --- BOWL ---
    RoomItem(
      id: 'bowl_basic',
      slot: RoomSlot.bowl,
      name: 'Мисочка',
      subtitle: 'Классическая керамика',
      price: 0,
      swatch: Color(0xFF88BBD6),
      isDefault: true,
    ),
    RoomItem(
      id: 'bowl_fish',
      slot: RoomSlot.bowl,
      name: 'Двойная с рыбками',
      subtitle: 'Вкусный обед и вода',
      price: 50,
      swatch: Color(0xFFF09854),
    ),
    RoomItem(
      id: 'bowl_fountain',
      slot: RoomSlot.bowl,
      name: 'Фонтанчик-поилка',
      subtitle: 'С живыми брызгами',
      price: 95,
      swatch: Color(0xFF66D1D1),
    ),
    RoomItem(
      id: 'bowl_sakura',
      slot: RoomSlot.bowl,
      name: 'Пиалка сакура',
      subtitle: 'С тёплым молочком',
      price: 75,
      swatch: Color(0xFFF4A9C1),
    ),
  ];

  static Map<String, String> get defaultEquipped => <String, String>{
    for (final item in all)
      if (item.isDefault) item.slot.name: item.id,
  };

  static Set<String> get defaultOwned => <String>{
    for (final item in all)
      if (item.isDefault) item.id,
  };

  static List<RoomItem> forSlot(RoomSlot slot) =>
      all.where((i) => i.slot == slot).toList(growable: false);

  static RoomItem byId(String id) =>
      all.firstWhere((i) => i.id == id, orElse: () => all.first);
}
