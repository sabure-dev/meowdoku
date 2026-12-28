# Подключение Supabase для онлайна (Meowdoku)

Проект Supabase уже создан и настроен:
- **Project**: `meowdoku` (`csankeglfgcgqpinhaas`)
- **Region**: `eu-north-1` (Стокгольм)
- **URL**: `https://csankeglfgcgqpinhaas.supabase.co`
- **Схема**: применена из [supabase/schema.sql](../supabase/schema.sql) (`profiles`, `friendships`, `rooms`, `room_players`), RLS проверен (0 замечаний security advisor), Realtime включён.

## Важный шаг в панели Supabase (один раз вручную)
Откройте **Authentication → Providers** в панели проекта и включите **Anonymous Sign-Ins** (вход без почты, чтобы игроки сразу получали свой код друга `MEOW-XXXX`).

## Сборка и запуск с живым Supabase
```bash
flutter build web --no-wasm-dry-run \
  --dart-define=SUPABASE_URL=https://csankeglfgcgqpinhaas.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_e9QTSceNbj_8-JZKfUnN5Q_dP-CMYqm
```

Индикатор вверху экрана **Онлайн** автоматически покажет **«Supabase подключён»**.
*(Без `--dart-define` приложение безопасно запускается в локальном демо-режиме.)*

## Автопубликация Android APK в 1 команду (локальный CD)
1. Один раз скопируйте шаблон и вставьте свой `Secret key` (`sb_secret_...` или legacy `service_role`) из **Project Settings → API Keys**:
   ```bash
   cp tool/.release.env.example tool/.release.env
   ```
   *(Файл `tool/.release.env` в `.gitignore` — ключ никогда не попадёт в git или внутрь APK.)*
2. Для каждого нового релиза (после обновления `version:` в `pubspec.yaml` и `AppVersion` в `app_update_service.dart`):
   ```bash
   ./tool/release_android.sh "Что нового в этом релизе"
   ```
   Полезные флаги: `--bump patch|minor|major` (авто-подъём версии в `pubspec.yaml` и `AppVersion`), `--tag` (авто-создание git-тега `vX.Y.Z`), `--skip-tests`, `--skip-build` (залить уже собранный APK), `--force` (`force_update = true`), `--keep N` (сколько последних APK оставлять в бакете; по умолчанию `1` — все старые `meowdoku-*.apk` удаляются автоматически после успешной публикации), `--dry-run` (проверить без загрузки).
