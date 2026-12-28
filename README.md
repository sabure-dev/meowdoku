# Meowdoku

Уютная кроссплатформенная логическая головоломка в духе **Queens / Star Battle** с питомцами на Flutter.

## Правила
На поле `N × N`, разбитом на `N` цветовых регионов, расставьте ровно `N` питомцев:
- 1 питомец на цвет;
- 1 питомец на строку и столбец;
- питомцы не могут касаться (включая диагонали).

## Быстрый старт
```bash
export PATH="$PATH:/Users/denoir/development/flutter/bin"
flutter pub get
flutter analyze
flutter test
flutter run -d web-server   # быстрый запуск в браузере (Safari / Firefox / Zen)
```

Документация и статус:
- [AGENTS.md](AGENTS.md)
- [docs/PROGRESS.md](docs/PROGRESS.md)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/GAME_RULES.md](docs/GAME_RULES.md)
- [docs/DECISIONS.md](docs/DECISIONS.md)
