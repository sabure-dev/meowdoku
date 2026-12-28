# Подключение Supabase для онлайна (Meowdoku)

Пока переменные окружения не заданы, раздел **Онлайн** автоматически работает в локальном **демо-режиме** (можно сразу тестировать друзей, лидерборд, кооп и гонки).

Чтобы включить настоящий онлайн между устройствами:

## 1. Создайте бесплатный проект на Supabase
1. Зайдите на https://supabase.com и создайте проект.
2. В разделе **Authentication → Providers** включите **Anonymous Sign-Ins** (вход без почты, по коду друга `MEOW-XXXX`).

## 2. Примените SQL-схему
Откройте **SQL Editor** и выполните содержимое файла [supabase/schema.sql](../supabase/schema.sql).

## 3. Запустите приложение с ключами проекта
Из **Settings → API** скопируйте `Project URL` и `anon / publishable key`:

```bash
flutter run -d web-server \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

Или для сборки Web / Android APK:

```bash
flutter build web --no-wasm-dry-run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

Индикатор вверху экрана **Онлайн** автоматически сменится на **«Supabase подключён»**.
