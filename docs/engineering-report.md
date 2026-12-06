# HabitFlow — Engineering Report

**Version:** 1.0.0 (code 1)
**Platform:** Android, Flutter 3.38.4 / Dart 3.10.3
**Package:** `com.habitflow.tracker`
**Date:** 5 December 2026

## 1. Product scope

HabitFlow is a single-purpose, offline habit tracker. Eight screens: onboarding/home,
habit library, add/edit habit, Discover, calendar, statistics, settings, about. No account,
no network, no ads, no analytics. All state is local.

## 2. Architecture

```
lib/
  app/        app.dart (MaterialApp.router + route toast host + reminder sync),
              app_shell.dart (floating nav + FAB + shell toast), router.dart
  core/       date helpers, stats engine, formatting, theme tokens, shared widgets
  data/       Drift database + tables + DAOs, repositories, models, seed catalogue,
              notification service
  features/   one folder per screen, Riverpod providers at the feature boundary
```

Key decisions:

- **State:** Riverpod 3 `NotifierProvider` throughout; providers are the only way widgets
  read repositories.
- **Persistence:** Drift over native `sqlite3`. Foreign-key cascade removes a habit's
  completions; a unique `(habitId, dateKey)` constraint prevents duplicate check-ins.
- **Time/statistics:** a pure, table-driven stats engine (`lib/core/stats/`) computes
  streaks, best streaks, monthly counts and consistency series from habit schedules and
  completion sets. It treats an unfinished "today" as still open, respects habit creation
  dates, and ignores completions on unscheduled days.
- **Notifications:** `flutter_local_notifications` with the `timezone` package. Reminder ids
  are derived from the habit id (`habitId * 10 + weekday`), so re-scheduling a habit is
  idempotent and disabling it cancels exactly its alarms. Inexact alarms are used
  deliberately; no exact-alarm permission.
- **Feedback:** all transient feedback goes through a custom toast system (`shell_toast.dart`)
  with a shell host (anchored above the floating nav, beside the FAB) and a global
  `RouteToastHost` for root routes. No Material `SnackBar` is used, because SnackBars can
  persist indefinitely when system animations are disabled and can cover the editor save bar.

## 3. Data model

| Table | Columns |
| --- | --- |
| `Habits` | id, title, note, category, iconKey, color, cadence (daily/custom), weekday mask, createdAt, reminderEnabled, reminderMinutes, archived |
| `Completions` | id, habitId (FK, cascade), dateKey (unique with habitId), completedAt |

Preferences (theme, week start, haptics, reminder master, onboarding) are stored in
`shared_preferences`.

## 4. Testing

### Automated

| Suite | Count | Covers |
| --- | --- | --- |
| `test/core/habit_stats_test.dart` | 34 | scheduling, daily/monthly totals, streak edge cases, week series |
| `test/core/date_x_test.dart` | 7 | midnight normalisation, key round-trip, ranges, labels |
| `test/core/habit_draft_test.dart` | 9 | trim/validation, weekday normalisation, reminder clearing |
| `test/data/habit_repository_test.dart` | 18 | CRUD, cascade, duplicate check-in, filtering, clearing |
| `test/data/discover_catalogue_test.dart` | 6 | unique ids, valid icon keys, categories |
| `test/widget_test.dart` | 4 | onboarding/dashboard empties, Discover add, toast anchoring |
| `test/app_flows_test.dart` | 16 | end-to-end widget flows (see below) |

Total: **82 passing**. `flutter analyze` is clean.

`app_flows_test.dart` covers: create+complete, custom cadence validation and rest day, edit
with history, reminder enable, reminder permission denial, search/filters, actions-sheet
delete with confirmation, Discover add/undo, statistics+calendar insights, empty states,
settings persistence/reset, notification denial, clear-all-data, about navigation, FAB
visibility by tab, deep-link edit with a single app bar, and a compact 360×640 overflow test.

### Manual device verification (Pixel 8, API 36, animations 0.0)

- Fresh install onboarding and first habit
- Permission deny → inline toast; grant → scheduling
- Reminder delivered at the scheduled minute (18:42 → 18:42:21) with channel
  `habit_reminders`, and tapping the notification opened the app and cleared it
- Disabling a reminder and the global master switch cancelled the Android `RTC_WAKEUP` alarm;
  re-enabling re-scheduled it (verified with `dumpsys alarm`)
- Delete + confirmation removed the habit and its completion; dashboard recalculated
- Clear all data emptied the library and cancelled all alarms
- Restart persistence, custom cadence creation, themes, week start, haptics, About,
  open-source licenses, reset preferences
- Release build (R8/minified) smoke-tested: launch, create habit, check-in, statistics,
  settings, clean logcat

## 5. Defects found and fixed during hardening

| # | Defect | Fix |
| --- | --- | --- |
| 1 | Home welcome hero overflowed at 360 dp | `Expanded` around the eyebrow text |
| 2 | Discover used an invalid icon key (`layers`) | mapped to a valid Lucide icon (`target`) |
| 3 | Deep-linked edit route without `extra` rendered a double app bar | status-driven `_EditorStatusScreen` + `habitAsync.when` |
| 4 | `clearReminder` left `reminderEnabled` true | clear flag now disables the reminder |
| 5 | Editor permission-denial SnackBar covered the save bar | toast offset above the save bar |
| 6 | Native SnackBars persisted with animations disabled | replaced all SnackBars with the custom toast system |
| 7 | FAB painted above modal sheet/dialog barriers | root-navigator dialogs; verified FAB is dimmed under the barrier |

## 6. Build & distribution

- Signed release APK and AAB with the upload keystore.
- AAB 52.0 MB; universal APK 62.9 MB; per-ABI APKs 21.1–24.8 MB.
- minSdk 24, target/compile SDK 36.
- Only `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED` (plus the generated
  non-exported receiver permission). No `INTERNET`.
- Release build verified to run under R8 with no runtime errors.

## 7. Known limitations

- Reminders use inexact alarms and may arrive after the chosen minute (by design, to avoid
  exact-alarm special access).
- No cross-device sync or backup (intentional privacy trade-off).
- Phone-first layout; tablet layouts are responsive but untuned.
- No localization beyond English in 1.0.0.

## 8. Recommended next steps

1. Host the privacy policy and complete Play Console Data safety / content rating forms.
2. Capture and upload store graphics from `docs/play-store-listing.md`.
3. Enroll in Play App Signing and upload the AAB.
4. Optional: add golden tests for the card system and a CI workflow running analyze/test.
