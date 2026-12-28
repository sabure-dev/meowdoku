# Архитектура Meowdoku

## Слои и поток данных

```text
presentation (Flutter widgets)
   │  действия игрока (tap, doubleTap, swipeX, undo, hint)
   ▼
state (GameController : ChangeNotifier)
   │  чистые операции и проверки
   ▼
domain (Pure Dart — без Flutter)
   models/ (Puzzle, CellCoord, CellState, GameMove, Difficulty)
   rules.dart       — валидация 3 правил, конфликты, расчёт авто-X
   solver.dart      — бэктрекинг (проверка единственности == 1) + логический солвер
   generator.dart   — генерация связных регионов с уникальным решением
   hint_engine.dart — объяснимые логические подсказки
```

## Ключевые сущности

### `Puzzle`
- `id`: String / int (номер уровня или хэш для случайного)
- `size`: int (`N`, от 5 до 10)
- `regions`: `List<List<int>>` (`N × N`, индекс региона `0..N-1`)
- `solution`: `List<int>` (длина `N`: `solution[row] = col` — единственное решение)
- `difficulty`: `Difficulty` (`easy`, `medium`, `hard`, `expert`)

### `CellState` (внутри `GameController`)
Разделяем ручные и автоматические отметки, чтобы Undo и снятие питомца работали предсказуемо:
- `hasPet`: bool
- `manualCross`: bool
- `autoCrossCount`: int (сколько поставленных питомцев закрывают эту клетку)
- Эффективный показ крестика: `!hasPet && (manualCross || autoCrossCount > 0)`

### `PetSkin` (будущая коллекция питомцев)
Абстрагирует визуальную тему фигур:
- `id`: String (`'cat'`, позже `'corgi'`, `'shiba'`, `'calico'`, `'bunny'`…)
- `displayName`: String
- `headAsset`: String (SVG)
- `silhouetteAsset`: String (SVG)
- `lifeAsset`: String (SVG — `'fish'` для кошки, `'bone'` для собачки и т.д.)
- `ruleLabels`: подписи для 3 карточек правил («1 кошка на цвет» и т.п.)

## Целевые платформы
- Быстрый цикл разработки на macOS (без полного Xcode): **Web** (в браузере) / автоматические `dart test` и `flutter test`.
- Нативная проверка на macOS: при установке полного Xcode (по желанию позже).
- Реальное устройство пользователя: **Android (Samsung)** — сборка APK через Android SDK / Gradle.
