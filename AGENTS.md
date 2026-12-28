# AGENTS.md — Meowdoku

Компактный справочник для ИИ-агентов. Держи этот файл коротким (до ~120 строк).

## О проекте
Кроссплатформенная мобильная головоломка **Meowdoku** (Queens / Star Battle с питомцами) на Flutter + Dart.
- Правила, очки и UX: см. `docs/GAME_RULES.md`.
- Архитектура и слои: см. `docs/ARCHITECTURE.md`.
- Принятые решения (ADR): см. `docs/DECISIONS.md`.
- Статус milestones и заметки ревью: см. `docs/PROGRESS.md`.

## Окружение и команды
Flutter SDK установлен в `/Users/denoir/development/flutter/bin` (если не в `PATH`, используй полный путь или добавь в `~/.zshrc`).
- Анализ кода: `flutter analyze`
- Все тесты: `flutter test`
- Только доменные тесты (быстро, без Flutter): `dart test test/domain`
- Генерация уровней: `dart run tool/generate_levels.dart`
- Запуск в браузере (быстрый превью на macOS без Xcode): `flutter run -d web-server` (или `flutter build web`)
- Сборка Android (Samsung): `flutter build apk --release`

## Карта репозитория
- `lib/app/` — тема, цветовая палитра, типографика, роутинг.
- `lib/core/` — общие утилиты, `PetSkin`/коллекция питомцев, хранилище (`shared_preferences`).
- `lib/features/game/domain/` — **чистый Dart** (ЗАПРЕЩЕНЫ импорты `flutter/*`!): модели, правила, солвер, генератор, подсказки.
- `lib/features/game/state/` — контроллер партии (`ChangeNotifier`): тапы, свайп `X`, авто-`X`, Undo/Redo, жизни, очки.
- `lib/features/game/presentation/` — игровой экран, адаптивная доска, трекер питомцев, панель правил, модалки.
- `lib/features/home/` — главный экран.
- `lib/features/levels/` — выбор уровней и кампания.
- `lib/features/settings/` — настройки (авто-`X`, мягкий режим, звук, вибрация, сброс).
- `assets/icons/` — векторные SVG-иконки питомцев, жизней, мини-схем правил.
- `assets/levels/` — предсгенерированный проверенный JSON-пак уровней.
- `tool/` — CLI-утилиты (генерация уровней).
- `test/` — `domain/`, `state/`, `widget/`.

## Правила разработки
1. **Не ломай изоляцию `domain/`** — никаких Flutter-импортов и UI-зависимостей внутри.
2. **Минимум зависимостей** — стейт через встроенные `ChangeNotifier` / `ValueNotifier`.
3. **Абстракция `PetSkin`** — не хардкодь кошку/рыбку в логике доски; бери иконки и подписи из активного `PetSkin`.
4. **Управление**: одиночный тап = `X`, двойной тап = питомец, свайп = рисование/стирание `X`.
5. **Чистый git**:
   - Небольшие коммиты в формате `feat(scope): ...`, `fix(scope): ...`, `test: ...`, `docs: ...`, `chore: ...`.
   - Перед коммитом: `flutter analyze` и релевантные тесты зелёные.
   - После завершения каждой milestone: обновить `docs/PROGRESS.md`, поставить тег `v0.x.0-mN`, спросить мнение пользователя.
6. **Экономия токенов**:
   - Сначала читай `docs/PROGRESS.md` и нужный файл из `docs/`, а не всю кодовую базу.
   - Держи файлы небольшими (желательно до 250–300 строк) и модульными.
