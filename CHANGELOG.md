# Changelog

## [1.0.0-eclipse] - 2026-12-19

### Attribution
Forked from **BlackHole** (`v1.15.8+39`), originally created by **Ankit Sangwan** (`Sangwan5688/BlackHole`), licensed under GPL-3.0.

### Changes by Rishi Chowdary (`Immortal4728/ECLIPSE`)
- Rebranded application identity, launcher icons, and documentation to **Eclipse**.
- Upgraded Flutter/Gradle build compatibility (`Gradle 7.5`, `cached_network_image ^3.3.1`, `audiotagger ^2.2.1`, multidex enabled).
- Fixed dark-mode text contrast in `AppTheme`, `AuthScreen`, and `PrefScreen` (`ColorScheme.dark` / `ColorScheme.light`).
- Fixed JioSaavn Home API URL encoding (`Uri.parse`) and added retry handling in `SaavnHomePage`.
- Removed obsolete/broken `Top Charts` and `YouTube` bottom-bar tabs; replaced with `Search` and `Playlists` (with Spotify import).
- Removed country selector from startup and settings (defaulting local charts to `India`) and removed home section blacklist button and `Last Session` section.
- Removed `ios/`, `linux/`, and `macos/` platform folders to focus on Android.

