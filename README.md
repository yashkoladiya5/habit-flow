# HabitFlow

A focused, offline-first daily habit tracker for Android, built with Flutter.

HabitFlow is intentionally quiet: no account, no network calls, no analytics. Habits,
completions and preferences live in a private on-device SQLite database. Reminders are
scheduled locally by Android and can be turned off at any time.

## Highlights

- Daily dashboard with streaks, completion ring and a seven-day strip
- Habit library with search, category filters, actions sheet and confirmation
- Optional reminder per habit, scheduled with inexact Android alarms
- Statistics (streaks, best streak, consistency, monthly heatmap) and calendar history
- Bundled Discover catalogue of starter habits (no network required)
- Light, dark and system themes; Monday/Sunday week start; haptic feedback toggle
- First-class empty states, anchored toast feedback and compact-device layout safety

## Stack

| Layer | Choice |
| --- | --- |
| UI | Flutter 3.38, Material 3, custom design tokens |
| State | Riverpod 3 (`NotifierProvider`) |
| Navigation | go_router with a stateful shell |
| Persistence | Drift + SQLite (native `sqlite3`) |
| Notifications | `flutter_local_notifications` + `timezone` |
| Charts | `fl_chart` |
| Icons | Lucide |

## Project layout

```
lib/
  app/            App shell, router, theme/reminder sync
  core/           Date helpers, stats engine, formatting, theme, widgets
  data/           Drift database, repositories, models, seed catalogue, notifications
  features/       home, habits, calendar, statistics, settings, about, onboarding
test/             Unit, database and end-to-end widget tests
docs/             Privacy policy, store listing, data safety, signing and release docs
```

## Development

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs --force-jit
flutter analyze
flutter test
flutter run
```

Drift code generation is required after changing `lib/data/database/app_database.dart`
or any table/DAO definition.

## Release builds

Signing is configured through `android/key.properties` (git-ignored). See
[`docs/signing.md`](docs/signing.md).

```bash
flutter build appbundle --release      # Play Store upload artifact
flutter build apk --release            # universal APK for sideloading/QA
flutter build apk --release --split-per-abi
```

## Documentation

- [`docs/privacy-policy.md`](docs/privacy-policy.md)
- [`docs/play-store-listing.md`](docs/play-store-listing.md)
- [`docs/data-safety.md`](docs/data-safety.md)
- [`docs/permission-audit.md`](docs/permission-audit.md)
- [`docs/signing.md`](docs/signing.md)
- [`docs/release-checklist.md`](docs/release-checklist.md)
- [`docs/engineering-report.md`](docs/engineering-report.md)

## License

Proprietary. All rights reserved by the publisher.
