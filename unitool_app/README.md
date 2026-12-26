# UniTool

UniTool is a Flutter marketplace for university students to rent, buy, sell, and request academic tools.

## Features

- Browse, search, and filter tools
- List tools for rent or sale, and manage orders and rentals
- Student profiles, chat, and notifications
- UniShare requests and offers
- Optional AI assistant

## Tech stack

- Flutter and Dart
- Supabase Auth, Database, Storage, and Realtime
- Bloc / Cubit
- SQLite and SharedPreferences
- OpenStreetMap

## 📂 Project Structure

```text
unitool_app/
├── api/          # Marketplace proxy
├── assets/       # Images, fonts, and animations
├── docs/         # Project documentation
├── lib/
│   ├── config/   # Routes and navigation
│   ├── core/     # Shared services and utilities
│   ├── features/ # App features
│   └── shared/   # Reusable widgets
├── supabase/     # SQL scripts and migrations
├── test/         # Tests
├── android/
├── ios/
├── linux/
├── macos/
├── web/
├── windows/
├── pubspec.yaml
└── README.md
```

## 🎥 Demo Video

- Link: `[https://drive.google.com/drive/u/3/folders/19GK9EIyilDemuU4zgXVVfYJRPNk78sLP]`

## 🌐 API / Backend

- Supabase Auth, Database, Storage, and Realtime
- Dart marketplace proxy

## 🚀 Getting Started

- Install Flutter SDK (Dart `^3.10.8`)
- Configure Supabase credentials
- Install packages and run the app:

```sh
flutter pub get
```

Provide your Supabase **Project URL** and **anon/public key** as Dart defines when launching the app. Find both in your Supabase dashboard under **Project Settings → API**. Replace `YOUR_PROJECT_URL` and `YOUR_ANON_KEY` with the values from your project before running:

```sh
flutter run --dart-define=SUPABASE_URL=https://tshspojyzvcjzwvjmlhk.supabase.co--dart-define=SUPABASE_ANON_KEY=sb_publishable_Mo-TK0EusbTq8bTJT-QBmQ_tzpFQ6nZ
```

PowerShell users can use the same command on one line. The values are compiled into that local app build; do not commit credentials or use a Supabase `service_role` key in the Flutter app. Supabase Row Level Security (RLS) must protect database access.

The AI assistant also accepts an optional Groq key through `GROQ_API_KEY`. Add `--dart-define=GROQ_API_KEY=YOUR_GROQ_API_KEY` to the run command to enable it. Do not commit this key. A key included in a client app can be extracted, so use a secured backend for production AI requests.

If the Supabase defines are missing, the app displays a configuration message instead of starting.

## Supabase setup

The `supabase/migrations/` directory contains database migrations used by the app. Apply the migrations to your Supabase project in order before using database-backed features. Review the SQL and your project’s RLS policies before deploying.

## Project layout

```text
api/       Marketplace proxy
assets/    Images, fonts, and animations
docs/      Project documentation
lib/       Flutter application source
supabase/  Database migrations and SQL utilities
test/      Tests
```

## Demo

[Demo video and files](https://drive.google.com/drive/u/3/folders/19GK9EIyilDemuU4zgXVVfYJRPNk78sLP)

## Author

**Anwaar Mohamed**

Flutter Developer