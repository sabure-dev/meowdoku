import 'dart:math';

/// Rich pool of **45+ context-aware mini-stories & quirks** so the Cat House
/// Diary and live floating interactions never feel repetitive!
class HouseEventsCatalog {
  const HouseEventsCatalog._();

  static const List<String> _general = <String>[
    '{a} потянулся и сладко зевнул во весь ротик.',
    '{a} пытался поймать пылинку в солнечном луче.',
    '{a} аккуратно умыл ушки и стал ещё пушистее.',
    '{a} задумчиво уставился в потолок, будто видит призрака.',
    '{a} свернулся в идеальную булочку с корицей.',
    '{a} сделал «кусь» воображаемому жучку.',
    '{a} перебирал лапками воздух во сне.',
    '{a} прошёл кругом по коврику три раза, выбирая место.',
    '{a} сидел ровно как статуэтка, глядя в окно.',
    '{a} громко замурчал, услышав шаги в меню.',
    '{a} нашёл потерянную ниточку и гордо её притащил.',
    '{a} чуть не уснул прямо сидя, но вовремя моргнул.',
    '{a} проверял лапкой, мягкий ли сегодня коврик.',
    '{a} спрятался за хвостом и думает, что его не видно.',
    '{a} устроил вечерний тыгыдык по всему полу!',
    '{a} подмигнул тебе с очень хитрым видом.',
  ];

  static const List<String> _pair = <String>[
    '{a} и {b} уснули калачиком, прижавшись спинками!',
    '{a} и {b} устроили весёлые догонялки вокруг коврика!',
    '{a} заботливо вылизал ушко {b}.',
    '{a} и {b} синхронно повернули головы на шорох!',
    '{a} уступил самое тёплое место {b} (настоящий джентльмен).',
    '{a} и {b} полчаса смотрели друг на друга и оба заснули.',
    '{a} тихонько подкрался к {b} и сделал «буп!» носиком.',
    '{a} и {b} делят солнечное пятнышко на полу.',
  ];

  static const List<String> _fireplace = <String>[
    '{a} придвинулся поближе к камину и греет лапки 🔥',
    '{a} уснул под мягкое потрескивание угольков.',
    '{a} щурится от тёплого огонька в камине.',
  ];

  static const List<String> _aquarium = <String>[
    '{a} прижал носик к аквариуму и считает рыбок 🐟',
    '{a} пытался поймать пузырёк через стекло!',
    '{a} заворожённо следит за оранжевой рыбкой.',
  ];

  static const List<String> _tower = <String>[
    '{a} забрался на самый верх когтеточки и правит комнатой!',
    '{a} старательно точит коготки — мебель спасена!',
  ];

  static const List<String> _snow = <String>[
    '{a} ловит лапкой снежинки через стекло ❄️',
    '{a} рад, что дома тепло, а за окном метель.',
  ];

  static const List<String> _rain = <String>[
    '{a} следит, как капли дождя бегут по стеклу 🌧',
    '{a} сладко дремлет под шум дождика.',
  ];

  static const List<String> _sakura = <String>[
    '{a} любуется розовыми лепестками сакуры за окном 🌸',
    '{a} поймал настроение весны и стал ещё добрее.',
  ];

  static const List<String> _sunset = <String>[
    '{a} стал совсем золотистым в лучах заката 🌅',
    '{a} провожает солнышко спокойным взглядом.',
  ];

  static const List<String> _garden = <String>[
    '{a} обнюхал новый листик на нашем деревце 🌱',
    '{a} забрался на ветку в Садике и наблюдает за небом!',
    '{a} греется в тёплом стеклянном уголке оранжереи.',
    '{a} охотится за солнечными зайчиками на досках террасы.',
  ];

  static const List<String> _surprise = <String>[
    '{a} нашёл кленовый листик и принёс его тебе!',
    '{a} поймал «плюс к удаче» на следующий уровень!',
    '{a} оставил на полу невидимую записку: «Люблю!»',
    '{a} считает, что сегодня лучший день для головоломок.',
  ];

  static String generateLine({
    required Random rng,
    required List<String> catNames,
    required String windowId,
    required Set<String> toys,
    required Set<String> plants,
    int treeStage = 0,
  }) {
    final pool = <String>[..._general, ..._surprise];
    if (catNames.length >= 2) pool.addAll(_pair);
    if (plants.contains('plant_fireplace')) pool.addAll(_fireplace);
    if (toys.contains('toy_aquarium')) pool.addAll(_aquarium);
    if (toys.contains('toy_tower')) pool.addAll(_tower);
    if (windowId == 'win_snow') pool.addAll(_snow);
    if (windowId == 'win_rain') pool.addAll(_rain);
    if (windowId == 'win_sakura') pool.addAll(_sakura);
    if (windowId == 'win_sunset') pool.addAll(_sunset);
    if (treeStage >= 1) pool.addAll(_garden);

    final tpl = pool[rng.nextInt(pool.length)];
    final a = catNames.isNotEmpty ? catNames[rng.nextInt(catNames.length)] : 'Котик';
    final others = catNames.where((n) => n != a).toList();
    final b = others.isNotEmpty ? others[rng.nextInt(others.length)] : 'Рыжик';
    return tpl.replaceAll('{a}', a).replaceAll('{b}', b);
  }
}
