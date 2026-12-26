# NutriMane

NutriMane is a nutrition-only Android app built by merging the pieces the user asked for from:

- **OpenNutriTracker** — food search, barcode scanning, diary, trends, local favourites/cache, and Health Connect integration
- **GymMane** — dark modern UI, animated water/protein vessels, supplements tracker, and protein profile

## What is included

- Full Flutter/Dart source for the whole app
- GymMane-style dark theme and custom nutrition dashboard
- Animated water and protein shake tiles
- Supplements tracker with daily check-off
- Protein profile card
- OpenNutriTracker’s search, barcode scanning, diary, and trends
- Health Connect integration for workouts, calories, body weight, and nutrition write-back
- Local encrypted Hive storage for meals, water, supplements, and favourites
- Offline food cache and recent/favourite foods

## Build status

- The debug APK builds successfully with GitHub Actions and is attached to the [v1.0.0 release](https://github.com/mikeyrj303/nutrimane/releases/tag/v1.0.0).
- The UI is a first-pass GymMane-style redesign, not a pixel-for-pixel port of GymMane’s nutrition screen.

## Build the APK for free

Push this repo to GitHub and the included workflow at `.github/workflows/build-apk.yml` builds the debug APK automatically on every push. Download it from the repo's **Actions** tab → click the finished run → **Artifacts**. No paid service needed.

## Build locally

You need:

- Flutter 3.44.6 (pinned in `.fvmrc`)
- Android SDK 36
- Android NDK 28.2
- Gradle 9.5
- Android Gradle Plugin 9.1.1

Then run:

```bash
cp .env.example .env
flutter pub get
dart run build_runner build
flutter build apk --debug --flavor full
```

## License

GPL-3.0, with attribution to the original GymMane and OpenNutriTracker authors.
