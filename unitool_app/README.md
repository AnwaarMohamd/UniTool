# UniTool

A Flutter marketplace for university students to rent, buy, sell, and request academic tools.

## ✨ Features

- Browse, search, and filter tools
- List tools for rent or sale
- Manage listings, orders, and rentals
- Chat and notifications
- UniShare requests and offers
- AI assistant
- Student accounts and profiles

## 🛠 Tech Stack

- Flutter and Dart
- Supabase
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

```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=your_supabase_url --dart-define=SUPABASE_ANON_KEY=your_supabase_anon_key
```

## 📦 Dependencies

- `bloc`, `flutter_bloc`, `equatable`
- `supabase_flutter`, `dart_openai`
- `shared_preferences`, `sqflite`, `path_provider`
- `image_picker`, `file_picker`
- `flutter_map`, `latlong2`
- `flutter_stripe`, `share_plus`, `uuid`, `intl`
- `lottie`, `animate_do`, `smooth_page_indicator`, `shimmer`
- `cached_network_image`, `google_fonts`
- `cupertino_icons`, `remixicon`, `unicons`

## 📌 Notes

- Supabase credentials are configured using Dart defines.
- Built using Bloc/Cubit and feature-based architecture.

## 👨‍💻 Author

**Anwaar Mohamed**

Flutter Developer