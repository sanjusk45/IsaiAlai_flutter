<div align="center">

# IsaiAlai • இசையலை

**Tamil music streaming for Android, iOS and the web — with 8D surround audio and a built-in Super Admin studio.**

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web-1E63E9)
![Backend](https://img.shields.io/badge/backend-FastAPI-009688?logo=fastapi&logoColor=white)
![Version](https://img.shields.io/badge/version-1.0.1-F2364A)

</div>

---

## Contents

- [Features](#features)
- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Configuration](#configuration)
- [Releasing a new version (APK + in-app update)](#releasing-a-new-version-apk--in-app-update)
- [Project structure](#project-structure)
- [Related repositories](#related-repositories)
- [Author](#author)

## Features

### Listener app
- **Home** — greeting, Trending Now, Recently Played, Featured Playlists, New Releases, 8D Tamil Mixes and an endless "All Tamil Songs" feed.
- **Search & Browse** — songs, artists and albums (Super Admin catalog + JioSaavn), genre and mood cards.
- **Detail pages** — artist, album, genre, movie and playlist pages with *Play All* / *Shuffle*.
- **Player** — mini player and full-screen player, shuffle, repeat (all / one), sleep timer, lyrics and an editable *Up Next* queue. When a song ends the next one starts automatically; a song that fails to load is skipped.
- **8D surround audio** — streamed live from the backend, with slow / normal / fast orbit speeds.
- **Your Library** — liked songs, your playlists (rename, cover, reorder), followed artists and downloads.
- **Profile & Settings** — avatar and name, audio quality, sleep timer, clear cache, *Check for Updates*.
- **In-app updates** — Android users get a "New Update Available" popup and install the new APK without losing their login or playlists.

### Super Admin studio
- **Dashboard** — users, songs, streams today / this month, storage used.
- **Catalog manager** — search, filter, upload (audio + cover), edit and delete tracks.
- **Albums, playlists & movies** — curate official albums, pin featured playlists to Home.
- **Artists & genres** — artist profiles and genre / mood cards.
- **Users** — search, view activity, suspend, ban, assign Admin / Moderator roles.
- **Reports & scan logs** — user reports (broken audio, wrong lyrics…) and upload scan results.

No subscriptions and no ads.

## Tech stack

| Area | Choice |
|---|---|
| UI | Flutter (Material), custom light "glass" theme (`lib/theme/`) |
| State | `provider` with a single `AppState` |
| Audio | `just_audio` + `just_audio_background` (lock-screen & notification controls) |
| Networking | `http` (`ApiClient` with JWT access + refresh tokens) |
| Storage | `shared_preferences` |
| App updates | `package_info_plus`, `ota_update`, `url_launcher` |
| Backend | FastAPI + PostgreSQL on Render ([lsaiAlai_service](https://github.com/sanjusk45/lsaiAlai_service)) |

## Architecture

```
 Screens (lib/user, lib/super_admin, lib/auth)
        │  read & call
        ▼
 AppState (lib/state/app_state.dart) ── player, queue, library, admin actions
        │  talks only to interfaces
        ▼
 MusicService · AuthService · LibraryStorage   (lib/services/*.dart)
        │                                 │
        ▼                                 ▼
 Api* implementations (lib/services/api)   Mock* implementations (offline demo)
        │
        ▼
 IsaiAlai FastAPI backend  ──►  PostgreSQL · Supabase Storage · JioSaavn · FFmpeg (8D)
```

Screens never call the network directly. Swapping the real API for the offline demo is a single build flag.

## Getting started

### Prerequisites
- Flutter SDK (stable channel) with Dart 3
- Android Studio / Android SDK for Android builds, Xcode for iOS
- Optional: the [backend](https://github.com/sanjusk45/lsaiAlai_service) running locally

### Run

```bash
flutter pub get

flutter run                                              # live Render backend
flutter run -d chrome                                    # web
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000   # local backend (Android emulator)
flutter run --dart-define=USE_MOCK=true                  # offline demo data, no server
```

> **Offline demo accounts** (only with `USE_MOCK=true`): `admin@soundwave.local` / `admin123` (Super Admin), `karthik@gmail.com` / `123456` (listener).

## Configuration

| Setting | Where | Default |
|---|---|---|
| Backend URL | `lib/config/app_config.dart` or `--dart-define=API_BASE_URL=…` | `https://lsaialai-service.onrender.com` |
| Offline demo | `--dart-define=USE_MOCK=true` | `false` |
| App version | `version:` in `pubspec.yaml` | `1.0.1+2` |
| Update popup | backend `APP_*` environment variables | see below |

## Releasing a new version (APK + in-app update)

The app is distributed as APKs from **GitHub Releases** (not the Play Store). Existing users are told about new versions by the backend.

**1. Bump the version** in `pubspec.yaml` — the number after `+` must go up every release:

```yaml
version: 1.0.1+2   # next release: 1.0.2+3
```

**2. Build** (same computer / same signing key as before — see the warning below):

```bash
flutter build apk --release                  # universal APK
flutter build apk --release --split-per-abi  # arm64 / armv7 / x86_64 APKs
```

**3. Publish** a GitHub release tagged `vX.Y.Z` with these four files (names matter — the app picks the one matching the installed type):

| Build output | Upload as |
|---|---|
| `app-release.apk` | `IsaiAlai-universal.apk` |
| `app-arm64-v8a-release.apk` | `IsaiAlai-arm64.apk` |
| `app-armeabi-v7a-release.apk` | `IsaiAlai-armv7.apk` |
| `app-x86_64-release.apk` | `IsaiAlai-x86_64.apk` |

**4. Announce it** — in the Render dashboard, set the backend environment variables and redeploy:

```
APP_LATEST_VERSION=1.0.2
APP_BUILD_NUMBER=3          # the "+N" from pubspec.yaml
APP_FORCE_UPDATE=false      # true = users cannot skip it
APP_RELEASE_NOTES=What's new in this version
```

Users opening the app now see **"New Update Available!"**. *Update Now* downloads the matching APK and opens Android's installer; logins, playlists and settings are kept. Users can also tap **Settings → Check for Updates**.

> [!WARNING]
> **Keep the signing key.** Release APKs are currently signed with this computer's debug key (`%USERPROFILE%\.android\debug.keystore`). Android only installs an update if it is signed with the *same* key. Back that file up somewhere safe — if it is lost, existing users must uninstall and lose their local data. Moving to a dedicated release keystore also requires one reinstall, so plan it before the user base grows.

> [!NOTE]
> Per-CPU APKs get Android version codes like `2002` (arm64) while the universal APK gets `2`. Android refuses to install a universal APK over a per-CPU one, so always upload all four files.

## Project structure

```
lib/
├── main.dart                 App entry, routes, session gate
├── config/app_config.dart    Backend URL and build flags
├── state/app_state.dart      App state, player, queue, library, admin actions
├── models/                   Song, Artist, Album, Genre, Movie, Playlist, User…
├── services/
│   ├── api/                  REST client + API-backed services
│   ├── *_service.dart        Service interfaces (+ offline mock versions)
│   └── update_service.dart   In-app update check
├── auth/                     Splash, Login, Sign up, Forgot password
├── navigation/               Bottom navigation + floating mini player
├── user/                     Listener screens and player widgets
├── super_admin/              Super Admin studio screens
├── widgets/                  Shared widgets (logo, update dialog, "Powered by")
└── theme/                    Colours and theme
```

## Related repositories

- **Backend:** [sanjusk45/lsaiAlai_service](https://github.com/sanjusk45/lsaiAlai_service) — FastAPI, PostgreSQL, Supabase Storage, JioSaavn, live 8D audio.

## Author

Built and maintained by **[@sanjusk45](https://github.com/sanjusk45)**.

<div align="center">
<sub>Powered by <a href="https://github.com/sanjusk45">github.com/sanjusk45</a></sub>
</div>
