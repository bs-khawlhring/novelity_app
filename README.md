# 📚 Novelity App

An interactive cross-platform book reading app built with **Flutter + Supabase**.
Books come alive with animated scenes, text-to-speech, and comprehension quizzes.

---

## ✨ Features

| Feature | Status |
|---|---|
| 🔐 Auth (Email/Password via Supabase) | ✅ |
| 📚 Book Library (Supabase DB) | ✅ |
| 📷 QR Code Scanner | ✅ |
| 🔍 OCR Text Scanner (ML Kit) | ✅ |
| 🎨 Scene → Animation Engine | ✅ |
| 🔊 Text-to-Speech with word highlighting | ✅ |
| 🧪 Quiz MCQ Engine | ✅ |
| 📊 Progress Dashboard + Achievements | ✅ |
| 🌐 Cross-platform (iOS, Android, Web, Desktop) | ✅ |

---

## 🚀 Quick Start

### 1. Prerequisites
```bash
flutter --version   # >= 3.x
dart --version      # >= 3.x
```

### 2. Clone & install
```bash
git clone <your-repo>
cd novelity_app
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### 3. Setup Supabase

1. Go to [supabase.com](https://supabase.com) → Create new project
2. Open **SQL Editor** → paste contents of `supabase_schema.sql` → Run
3. Go to **Settings → API** → copy `Project URL` and `anon public` key
4. Paste into `lib/core/constants/supabase_constants.dart`:

```dart
static const String supabaseUrl = 'https://YOUR_PROJECT.supabase.co';
static const String supabaseAnonKey = 'YOUR_ANON_KEY';
```

### 4. Run the app
```bash
flutter run                        # default device
flutter run -d chrome              # web
flutter run -d windows             # desktop
```

---

## 📁 Project Structure

```
lib/
├── main.dart
├── core/
│   ├── constants/          # Supabase keys, app constants
│   ├── router/             # GoRouter navigation
│   └── theme/              # App theme (dark/light)
├── features/
│   ├── auth/               # Login, Register, Splash
│   ├── home/               # Book library dashboard
│   ├── scanner/            # QR + OCR scanner
│   ├── reader/             # Page reader + TTS + animations
│   ├── quiz/               # MCQ quiz engine
│   └── progress/           # Stats + achievements
└── shared/
    ├── models/             # Book, Page, Quiz, Progress models
    └── widgets/            # Reusable UI components
```

---

## 🗄️ Supabase Schema

```
profiles          → User accounts + streak
books             → Book library
pages             → Book pages with scene/animation keys
quizzes           → MCQ questions per page
quiz_results      → User answers
user_progress     → Per-book reading progress
```

---

## 🎨 Scene → Animation Mapping

When a page is loaded, the `SceneMapper` class auto-detects the scene type from the page text:

```
"forest" → forest_scene → assets/animations/forest.json
"battle" → battle_scene → assets/animations/battle.json
"ocean"  → ocean_scene  → assets/animations/ocean.json
...
```

Add your Lottie `.json` files to `assets/animations/` to match these keys.
Free Lottie animations: [lottiefiles.com](https://lottiefiles.com)

---

## 📱 QR Code Format

QR codes on book pages should encode:
```
novelity://book/{bookId}/page/{pageId}
```

---

## 🔑 Code Generation

After modifying any `@riverpod`, `@freezed`, or `@JsonSerializable` classes:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

---

## 📦 Key Packages

| Package | Purpose |
|---|---|
| `supabase_flutter` | Backend (auth, DB, storage) |
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `mobile_scanner` | QR code scanning |
| `google_mlkit_text_recognition` | OCR |
| `flutter_tts` | Text-to-speech |
| `lottie` | Animations |
| `flutter_animate` | UI animations |
| `freezed` | Immutable models |

---

## 🗺️ Roadmap

- [ ] Phase 1 (MVP): Auth + Library + QR Scan + Static animations + Quiz ✅
- [ ] Phase 2: Camera OCR + Dynamic animation mapping + TTS word sync
- [ ] Phase 3: AI-generated scene images (Supabase Edge Functions + OpenAI)
- [ ] Phase 4: Multi-language TTS + Parental controls + Offline mode

---

## 🏗️ Architecture

```
Feature
  ├── data/           # Supabase queries
  ├── providers/      # Riverpod state (generated)
  └── presentation/
      ├── screens/    # Full page UI
      └── widgets/    # Composable components
```

Clean Architecture + Feature-based folder structure ensures every module is independently testable and scalable.
