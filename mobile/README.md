# BoardGameSnap - Mobile (Flutter)

Cross-platform mobile app (iOS + Android) for identifying board games from box photos and getting everything you need to play.

## Features

- Camera or gallery scan with on-device OCR, title cleanup, and a confirm/correct step
- Fast BGG search with local-first matches, ranking, and offline cache
- Persistent scan history
- Custom lists (Owned, Wishlist, Favorites, plus your own named lists)
- Manual add via BGG search or a custom entry
- Popular games that still load from cache when BGG is unavailable
- Game-night tools: turn timer, score tracker, dice, and per-game house rules
- Material 3 light/dark theme with large touch targets

## Getting Started

### 1. Install Flutter (if not already)

```bash
# macOS
brew install --cask flutter

export PATH="$HOME/flutter/bin:$PATH"
flutter doctor
```

### 2. Download Pre-built APK (no Flutter needed)

1. Go to https://github.com/Cyberj812/Board-Game-Identification/actions
2. Open the latest "Build Mobile Apps (Android + iOS)" run
3. Download the **board-game-snap-android-debug** artifact

### 3. Build locally

```bash
cd mobile
flutter pub get
flutter run
```

Or for APK:

```bash
flutter build apk --debug
```

### 4. BGG Token (optional)

Search and game details work without a token. A token improves rate limits and is required to import a BGG collection.

```bash
flutter build apk --debug --dart-define=BGG_TOKEN=YOUR_TOKEN_HERE --dart-define=BGG_USERNAME=YOUR_USERNAME_HERE
```

If no token is provided, the app continues to work and can still accept a token later in Settings.

## Project Structure

```
mobile/
├── lib/
│   ├── main.dart
│   ├── models/
│   ├── services/       # BGG, OCR, ranking, storage
│   ├── screens/
│   └── state/
├── android/
├── ios/
└── pubspec.yaml
```

## Phone test checklist

- Scan a box from camera and from gallery; edit the detected title and confirm the match
- Search a base game such as "Catan" and confirm the base game ranks above expansions
- Search with a small typo ("wingzpan") and with punctuation ("Brass Birmingham")
- Turn on airplane mode and reopen a previously viewed game plus the popular list
- Create a custom list, add a manual game, and attach house rules
- Use Next player, pause/resume, and score +/- on a small phone screen and with larger system text
