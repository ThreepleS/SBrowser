# SBrowser

> 🌐 Красивый кросс-платформенный AI-браузер для Windows и Android

## Стек технологий

| Слой | Технология |
|---|---|
| UI | Flutter (Dart) |
| Браузерное ядро (Windows) | WebView2 через `webview_windows` |
| Браузерное ядро (Android) | Android WebView через `flutter_inappwebview` |
| Синхронизация | Supabase (PostgreSQL + Realtime) |
| AI | Gemini 2.0 Flash + Google Vision API |
| Аутентификация | Supabase Auth (Google OAuth) |

## Структура проекта

```
SBrowser/
├── lib/
│   ├── main.dart                    ← Точка входа
│   ├── core/
│   │   ├── config/app_config.dart   ← API ключи и настройки
│   │   ├── theme/app_theme.dart     ← Dark glassmorphism тема
│   │   ├── router/app_router.dart   ← GoRouter навигация
│   │   ├── models/                  ← Data models (Freezed)
│   │   ├── providers/               ← Riverpod state management
│   │   └── services/                ← Бизнес-логика сервисы
│   └── features/
│       ├── browser/                 ← Главный экран браузера
│       │   └── widgets/             ← tab bar, address bar, AI orb...
│       ├── new_tab/                 ← Страница новой вкладки
│       ├── settings/                ← Настройки
│       └── auth/                    ← Авторизация
├── backend/
│   └── supabase/migrations/         ← SQL схема БД
└── pubspec.yaml                     ← Dependencies
```

## Быстрый старт

### 1. Установить Flutter
```bash
# Скачать с https://flutter.dev и добавить в PATH
flutter doctor
```

### 2. Настроить API ключи
Открой `lib/core/config/app_config.dart` и вставь:
- `supabaseUrl` и `supabaseAnonKey` из [supabase.com](https://supabase.com)
- `geminiApiKey` из [Google AI Studio](https://aistudio.google.com)

### 3. Создать Supabase БД
Скопируй SQL из `backend/supabase/migrations/001_initial_schema.sql` в SQL Editor Supabase

### 4. Запустить
```bash
flutter pub get
flutter run -d windows   # Для Windows
flutter run -d android   # Для Android
```

## AI Функции

- 🤖 **AI Orb** — плавающая кнопка доступа ко всем AI-инструментам
- 📝 **Summarize** — AI-саммари любой страницы (Gemini)
- 🌐 **Translate Page** — перевод страницы на лету
- 🖼️ **Visual Search** — выдели объект на фото и найди его
- 💬 **Chat with Page** — спроси AI о содержимом страницы
- ✨ **Generate Image** — создай изображение прямо в браузере

## Continuity (синхронизация)

- Открытые вкладки синхронизируются мгновенно через Supabase Realtime
- Shared Clipboard — скопировал на ПК → вставил на телефоне
- История, закладки, настройки — все синхронизированы
