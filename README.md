# SoundWave Tamil

Flutter music-streaming app for Tamil music: a user app plus a Super Admin panel.
Runs on **Android, iOS and Web**. No subscriptions or ads.

## Run

```
flutter pub get
flutter run                # phone / emulator
flutter run -d chrome      # web
```

Web admin console: open `/#/admin-login` (or tap **Super Admin Console** on the login screen).

## Demo accounts (mock backend only)

| Role      | Email                   | Password  |
|-----------|-------------------------|-----------|
| Admin     | admin@soundwave.local   | admin123  |
| User      | karthik@gmail.com       | 123456    |
| Moderator | priya@gmail.com         | 123456    |
| Suspended | arun@gmail.com          | 123456    |

New sign-ups work too. Accounts and catalog changes reset when the app restarts;
the signed-in session and each user's library (likes, playlists, follows,
downloads, recently played, settings) are saved on the device.

## Structure

```
lib/
  services/        Data layer. All mock data lives here.
    mock_data.dart       seed songs, artists, albums, genres, accounts, reports
    mock_database.dart   in-memory tables shared by the mock services
    music_service.dart   MusicService (catalog + admin)   + MockMusicService
    auth_service.dart    AuthService (login/signup/session) + MockAuthService
    library_storage.dart per-user library saved with shared_preferences
  state/app_state.dart   App state + player (queue, shuffle, repeat, sleep timer)
  models/                Song, Artist, Album, Genre, Playlist, PlatformUser, reports
  auth/                  Splash, Login, Sign up, Forgot password
  user/                  Home, Search & Browse, Genre, Artist, Album, Library,
                         Playlist view/edit, Lyrics & Queue, Profile, Settings
  super_admin/           Admin login, Dashboard, Catalog, Upload/Edit track,
                         Albums & Playlists, Artists & Genres, Users, Reports & Scans
```

## Going live

Implement `MusicService` and `AuthService` against your API and pass them in
`main.dart` instead of `MockMusicService()` / `MockAuthService()`. No screen
needs to change. Lyrics in the seed are placeholders; load licensed lyrics
from your provider.
