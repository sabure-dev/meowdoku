import 'package:material_ui/material_ui.dart';

/// Furniture & decor slots inside the interactive **Кото-дом**.
enum RoomSlot {
  window('Окно', Icons.window_rounded),
  rug('Коврик', Icons.layers_rounded),
  bed('Лежанка', Icons.bed_rounded),
  accessory('Наряды', Icons.checkroom_rounded),
  toy('Игрушка', Icons.toys_rounded),
  plant('Уют', Icons.local_florist_rounded),
  garden('Садик', Icons.park_rounded),
  attic('Чердак', Icons.nights_stay_rounded),
  kitchen('Кухня', Icons.local_cafe_rounded),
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
    this.previewAsset,
    this.isDefault = false,
  });

  final String id;
  final RoomSlot slot;
  final String name;
  final String subtitle;
  final int price;
  final Color swatch;
  final String? previewAsset;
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
      previewAsset: 'assets/icons/room_day.jpg',
      isDefault: true,
    ),
    RoomItem(
      id: 'win_sunset',
      slot: RoomSlot.window,
      name: 'Тёплый закат',
      subtitle: 'Солнце и персиковый свет',
      price: 40,
      swatch: Color(0xFFFFA573),
      previewAsset: 'assets/icons/room_sunset.jpg',
    ),
    RoomItem(
      id: 'win_snow',
      slot: RoomSlot.window,
      name: 'Зимний снегопад',
      subtitle: 'Живой снег за стеклом',
      price: 90,
      swatch: Color(0xFFBBDDF2),
      previewAsset: 'assets/icons/room_snow.jpg',
    ),
    RoomItem(
      id: 'win_rain',
      slot: RoomSlot.window,
      name: 'Уютный дождик',
      subtitle: 'Капли на стекле',
      price: 90,
      swatch: Color(0xFF7B9EB8),
      previewAsset: 'assets/icons/room_rain.jpg',
    ),
    RoomItem(
      id: 'win_sakura',
      slot: RoomSlot.window,
      name: 'Цветущая сакура',
      subtitle: 'Лепестки за окном',
      price: 110,
      swatch: Color(0xFFF6B7C9),
      previewAsset: 'assets/icons/room_sakura.jpg',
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
      previewAsset: 'assets/icons/rug_pink.png',
    ),
    RoomItem(
      id: 'rug_meadow',
      slot: RoomSlot.rug,
      name: 'Лужайка',
      subtitle: 'С ромашками',
      price: 55,
      swatch: Color(0xFF9CD18E),
      previewAsset: 'assets/icons/rug_meadow.png',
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
      previewAsset: 'assets/icons/rug_patchwork.png',
    ),
    RoomItem(
      id: 'rug_tartan',
      slot: RoomSlot.rug,
      name: 'Клетчатый плед',
      subtitle: 'Уютная карамель',
      price: 95,
      swatch: Color(0xFFC97A63),
      previewAsset: 'assets/icons/rug_tartan.png',
    ),

    // --- BED ---
    RoomItem(
      id: 'bed_box',
      slot: RoomSlot.bed,
      name: 'Коробка',
      subtitle: 'Лучший друг котика',
      price: 0,
      swatch: Color(0xFFD1A475),
      previewAsset: 'assets/icons/furn_box.png',
      isDefault: true,
    ),
    RoomItem(
      id: 'bed_pillow',
      slot: RoomSlot.bed,
      name: 'Мягкая подушка',
      subtitle: 'Лавандовый бархат',
      price: 45,
      swatch: Color(0xFFC3A6E3),
      previewAsset: 'assets/icons/furn_pillow.png',
    ),
    RoomItem(
      id: 'bed_basket',
      slot: RoomSlot.bed,
      name: 'Плетёная корзинка',
      subtitle: 'С тёплым пледом',
      price: 75,
      swatch: Color(0xFFC89B6B),
      previewAsset: 'assets/icons/furn_basket.png',
    ),
    RoomItem(
      id: 'bed_royal',
      slot: RoomSlot.bed,
      name: 'Королевский пуфик',
      subtitle: 'С золотой кисточкой',
      price: 130,
      swatch: Color(0xFFD86C8C),
      previewAsset: 'assets/icons/furn_royal.png',
    ),
    RoomItem(
      id: 'bed_tent',
      slot: RoomSlot.bed,
      name: 'Вигвам-домик',
      subtitle: 'Уютная палатка',
      price: 145,
      swatch: Color(0xFFE8CEAF),
      previewAsset: 'assets/icons/furn_tent.png',
    ),

    // --- ACCESSORY (ON CATS!) ---
    RoomItem(
      id: 'acc_none',
      slot: RoomSlot.accessory,
      name: 'Без наряда',
      subtitle: 'Естественная шубка',
      price: 0,
      swatch: Color(0xFFE6DCD2),
      isDefault: true,
    ),
    RoomItem(
      id: 'acc_daisy',
      slot: RoomSlot.accessory,
      name: 'Ромашка',
      subtitle: 'Нежный цветочек на ушке',
      price: 50,
      swatch: Color(0xFFFFE58F),
      previewAsset: 'assets/icons/acc_daisy.png',
    ),
    RoomItem(
      id: 'acc_bow',
      slot: RoomSlot.accessory,
      name: 'Бантик',
      subtitle: 'Коралловая ленточка',
      price: 55,
      swatch: Color(0xFFEF9286),
      previewAsset: 'assets/icons/acc_bow.png',
    ),
    RoomItem(
      id: 'acc_crown',
      slot: RoomSlot.accessory,
      name: 'Золотая корона',
      subtitle: 'Для самых важных котиков',
      price: 120,
      swatch: Color(0xFFF3C86A),
      previewAsset: 'assets/icons/acc_crown.png',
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
      subtitle: 'Котики прыгают наверх',
      price: 70,
      swatch: Color(0xFFD4B596),
      previewAsset: 'assets/icons/furn_tower.png',
    ),
    RoomItem(
      id: 'toy_aquarium',
      slot: RoomSlot.toy,
      name: 'Аквариум с рыбками',
      subtitle: 'Нажмите — пузырьки!',
      price: 110,
      swatch: Color(0xFF5DC4E8),
      previewAsset: 'assets/icons/furn_aquarium.png',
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
      subtitle: 'Снять весь доп. декор',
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
      previewAsset: 'assets/icons/furn_cactus.png',
    ),
    RoomItem(
      id: 'plant_monstera',
      slot: RoomSlot.plant,
      name: 'Монстера',
      subtitle: 'Большой горшок',
      price: 60,
      swatch: Color(0xFF4C9A63),
      previewAsset: 'assets/icons/furn_monstera.png',
    ),
    RoomItem(
      id: 'plant_lights',
      slot: RoomSlot.plant,
      name: 'Гирлянда',
      subtitle: 'Тёплые огоньки под потолком',
      price: 85,
      swatch: Color(0xFFFFD873),
    ),
    RoomItem(
      id: 'plant_arch',
      slot: RoomSlot.plant,
      name: 'Цветы на окне',
      subtitle: 'Акварельный ящичек с цветами',
      price: 100,
      swatch: Color(0xFFEAA0B5),
      previewAsset: 'assets/icons/furn_flowerbox.png',
    ),
    RoomItem(
      id: 'plant_fireplace',
      slot: RoomSlot.plant,
      name: 'Каминчик',
      subtitle: 'Нажмите — летят искры!',
      price: 150,
      swatch: Color(0xFFE07A48),
      previewAsset: 'assets/icons/furn_fireplace.png',
    ),

    // --- GARDEN / CONSERVATORY ---
    RoomItem(
      id: 'garden_watering_can',
      slot: RoomSlot.garden,
      name: 'Мятная лейка',
      subtitle: 'Уютная лейка у дерева',
      price: 55,
      swatch: Color(0xFF9AC5B4),
      previewAsset: 'assets/icons/garden_watering_can.png',
    ),
    RoomItem(
      id: 'garden_lights',
      slot: RoomSlot.garden,
      name: 'Фонарики под куполом',
      subtitle: 'Тёплый свет в оранжерее',
      price: 85,
      swatch: Color(0xFFFFD873),
    ),
    RoomItem(
      id: 'garden_bench',
      slot: RoomSlot.garden,
      name: 'Скамейка с пледом',
      subtitle: 'Уютная лавочка с подушкой',
      price: 125,
      swatch: Color(0xFFD9B28C),
      previewAsset: 'assets/icons/garden_bench.png',
    ),

    // --- ATTIC ---
    RoomItem(
      id: 'attic_moon_lamp',
      slot: RoomSlot.attic,
      name: 'Лунный ночник',
      subtitle: 'Мягко сияет ночью на чердаке',
      price: 90,
      swatch: Color(0xFFFFE599),
      previewAsset: 'assets/icons/attic_moon_lamp.png',
    ),
    RoomItem(
      id: 'attic_cushion',
      slot: RoomSlot.attic,
      name: 'Пуф со звёздами',
      subtitle: 'Лавандовая подушка для снов',
      price: 75,
      swatch: Color(0xFF9F96BD),
      previewAsset: 'assets/icons/attic_cushion.png',
    ),
    RoomItem(
      id: 'attic_globe',
      slot: RoomSlot.attic,
      name: 'Звёздный глобус',
      subtitle: 'Карта созвездий на подставке',
      price: 110,
      swatch: Color(0xFF6F8EB2),
      previewAsset: 'assets/icons/attic_globe.png',
    ),
    RoomItem(
      id: 'attic_books',
      slot: RoomSlot.attic,
      name: 'Стопка сказок',
      subtitle: 'Книжки с букетиком лаванды',
      price: 65,
      swatch: Color(0xFFA9BFA3),
      previewAsset: 'assets/icons/attic_books.png',
    ),

    // --- KITCHEN ---
    RoomItem(
      id: 'kitchen_cake',
      slot: RoomSlot.kitchen,
      name: 'Клубничный торт',
      subtitle: 'На ажурной фарфоровой подставке',
      price: 95,
      swatch: Color(0xFFF3B2C2),
      previewAsset: 'assets/icons/kitchen_cake.png',
    ),
    RoomItem(
      id: 'kitchen_breadbox',
      slot: RoomSlot.kitchen,
      name: 'Тарелка с круассанами',
      subtitle: 'Тёплая выпечка на салфетке',
      price: 85,
      swatch: Color(0xFFD9A66E),
      previewAsset: 'assets/icons/kitchen_breadbox.png',
    ),
    RoomItem(
      id: 'kitchen_toaster',
      slot: RoomSlot.kitchen,
      name: 'Розовый тостер',
      subtitle: 'Хрустящие тосты с маслом',
      price: 75,
      swatch: Color(0xFFF2B6B6),
      previewAsset: 'assets/icons/kitchen_toaster.png',
    ),
    RoomItem(
      id: 'kitchen_stool',
      slot: RoomSlot.kitchen,
      name: 'Табурет с подушкой',
      subtitle: 'Клетчатое сиденье у стола',
      price: 115,
      swatch: Color(0xFFE7B6BA),
      previewAsset: 'assets/icons/kitchen_stool.png',
    ),

    // --- BOWL ---
    RoomItem(
      id: 'bowl_basic',
      slot: RoomSlot.bowl,
      name: 'Мисочки',
      subtitle: 'Корм и вода на коврике',
      price: 0,
      swatch: Color(0xFFA2B39C),
      previewAsset: 'assets/icons/furn_bowls.png',
      isDefault: true,
    ),
    RoomItem(
      id: 'bowl_fountain',
      slot: RoomSlot.bowl,
      name: 'Фонтанчик-поилка',
      subtitle: 'Нажмите — брызги воды!',
      price: 95,
      swatch: Color(0xFF66D1D1),
      previewAsset: 'assets/icons/furn_fountain.png',
    ),
    RoomItem(
      id: 'bowl_sakura',
      slot: RoomSlot.bowl,
      name: 'Пиалка сакура',
      subtitle: 'С тёплым молочком',
      price: 75,
      swatch: Color(0xFFF4A9C1),
      previewAsset: 'assets/icons/furn_sakura_bowl.png',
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
