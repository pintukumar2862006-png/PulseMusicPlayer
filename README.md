# Pulse — Offline Music Player

Pulse is a premium, 100% offline Android music player built with Flutter. No internet permission, no ads, no login. Everything stays on the phone.

## Features

- **Splash and scan** — glossy orb, "THE NEXT HUMAN RHYTHM", one tap scan of the phone's audio.
- **Home** — time based greeting, Smart Mix built from your most played songs, Recently played, Most played, mini player.
- **Library** — Songs, Albums, Artists and Folders chips, Shuffle All with the song count, album/artist/folder detail pages, sorting, three dot menu on every song.
- **Now Playing** — large round artwork, title, artist and format, favourite, seek bar, shuffle, previous, play/pause, next, repeat off/all/one, chips for Lyrics, Queue, EQ and Timer, swipe down to close.
- **Lyrics** — reads a local `.lrc` file next to the song or one you pick, highlights the current line with a thin red bar, auto-scrolls, tap a line to seek.
- **Queue** — drag to reorder, swipe to remove with undo, shuffle, save the queue as a playlist.
- **Playlists** — two column grid with Favourites, create, rename, delete, reorder, `.m3u` export and import, JSON backup and restore.
- **Search** — instant offline search over title, artist and album with filters, highlighted results and recent searches.
- **Equalizer** — device bands and frequencies, presets (Custom, Rock, Pop, Bass), bass boost, virtualizer and loudness.
- **Settings** — sleep timer with fade out, crossfade, gapless playback, theme (Dark, Light, System), scan folders, hide audio under 30 seconds, headset controls, playlist backup.
- **Background playback** — notification and lock screen controls, audio focus, resume last song and position, play counts, playback speed, song info, share file, delete with the system confirmation.

## Design

- **Dark** — background `#000000`, surface `#0D0D0F`, text `#FFFFFF`, secondary `#85858A`, outline `#262628`, accent `#E0191E`.
- **Light** — background `#F7F7F8`, cards `#FFFFFF` with a `#E2E2E6` border, text `#111111`, secondary `#6B6B72`, accent `#E0191E`.
- Accent red is only used as a small accent: thin rim on artwork, selected chip, active tab line, current lyric bar, seek bar, favourite.
- Montserrat is bundled as an asset. Flat pills with thin outlines, 18dp cards, no shadows, no glows.

## Tech stack

- Flutter 3.50 (Dart 3.14), Riverpod, just_audio, audio_service, permission_handler, Hive, path_provider, share_plus, file_picker.
- A small Kotlin platform channel in `MainActivity.kt` for the MediaStore library scan and album artwork, bass boost, virtualizer and the system delete confirmation. `on_audio_query` was dropped because it has not been updated since 2023; the native query replaces it.

## Project structure

```
lib/
  main.dart                    app start: Hive, audio_service, providers
  app.dart                     MaterialApp with the light and dark themes
  core/
    theme/                     PulseColors ThemeExtension, themes
    utils/                     duration and greeting helpers
    widgets/                   orb, artwork, pill button, chips, mini player, song rows, song menu
  data/
    models.dart                Song and Playlist
    pulse_store.dart           all Hive storage
  services/
    pulse_audio_handler.dart   just_audio + audio_service engine
    player_controller.dart     queue, repeat, shuffle, speed, sleep timer, crossfade
    media_scanner.dart         MediaStore query and artwork over the platform channel
    library_controller.dart    scanning, sorting, play counts, favourites
    settings_controller.dart   preferences
    playlists_controller.dart  playlists, M3U, backup
    equalizer_controller.dart  equalizer, bass boost, virtualizer, loudness
    platform_bridge.dart       MethodChannel to Kotlin
  features/
    splash/ home/ library/ player/ playlists/ search/ equalizer/ settings/ shell/
android/                       Android project, manifest, Kotlin activity, icons
.github/workflows/build-apk.yml  builds the APK on every push
```

## Building the APK

Every push to `main` runs the **Build Pulse APK** workflow:

1. Installs Flutter 3.50.4 and Java 17.
2. Runs `flutter analyze` and `flutter test`.
3. Runs `flutter build apk --release`.
4. Uploads `Pulse-v1.0.0.apk` as an artifact **and** publishes it on a GitHub Release.

To get the APK on a phone: open the repository → **Releases** → open the latest release → download `Pulse-v1.0.0.apk` → tap it and allow "Install unknown apps" when asked.

You can also run the workflow by hand from the **Actions** tab → **Build Pulse APK** → **Run workflow**.

## Notes

- The app has **no INTERNET permission**. Nothing leaves the phone.
- The release APK is signed with the debug key, which is fine for testing on your own phone. For the Play Store, add your own keystore in `android/app/build.gradle.kts`.
- A home screen widget is not included yet.
