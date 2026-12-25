# Escape The City

A vibrant, clean, modern 2.5D three-lane endless-runner game for Android built with Flutter.

## Download & Install (Android)

Tap the link below on your Android phone to download and install (allow **Install unknown apps** if prompted):

- **Download for Android phones (`arm64-v8a`):** [escape-the-city-v1.0.0-arm64-v8a.apk](https://github.com/Jeremiah2003/escape-the-city/raw/releases/escape-the-city-v1.0.0-arm64-v8a.apk)
- **Older 32-bit Android phones (`armeabi-v7a`):** [escape-the-city-v1.0.0-armeabi-v7a.apk](https://github.com/Jeremiah2003/escape-the-city/raw/releases/escape-the-city-v1.0.0-armeabi-v7a.apk)

## Features

- **Vibrant 2.5D city visuals** — Dynamic sky cycles (sunset → dusk → teal morning), drifting clouds, parallax lit skyline, streetlamps, trees, grounded shadows, flashing police sirens, particles, speed lines, and floating score popups.
- **Responsive controls** — Swipe left/right to switch lanes, swipe up to jump, swipe down to slide (or fast-drop mid-air). Keyboard arrows/WASD also supported.
- **7 obstacle types** — Barriers, construction barricades, broken road potholes (jump), overhead steel gates (slide), roadblocks, moving cars, and police cruisers.
- **5 power-ups (upgradeable Lv 1–5)** — Coin Magnet, Shield, Turbo Boost (smash through hazards), Double Coins, and Slow Motion.
- **5 unlockable runners** — Sprint, Tempo, Nova, Blaze, and Apex with animated live previews.
- **Progression** — Daily missions with coin rewards, 8 milestone awards, personal bests, win streaks, and career stats saved offline.
- **Audio & settings** — Procedural synth music loop + sound effects with independent volume sliders, difficulty selector (`Easy`, `Medium`, `Hard`), and haptic feedback.

## Build from Source

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```
