# Release Checklist — HabitFlow

Run before every Play upload. All items were verified for 1.0.0 (code 1) on a Pixel 8 API 36
emulator with animation scales set to 0.0.

## Code quality

- [x] `flutter analyze` — no issues
- [x] `flutter test` — 82 tests pass
- [x] No debug prints, temporary logs or TODO blockers in `lib/`
- [x] Code generation is current (`dart run build_runner build --delete-conflicting-outputs --force-jit`)
- [x] Dependencies resolve from `pubspec.lock`

## Functional smoke test (device)

- [x] Fresh install → onboarding → create first habit
- [x] Create daily and custom-cadence habits; validation blocks empty names / no weekdays
- [x] Complete and un-complete a habit; dashboard ring, streak and weekly strip update
- [x] Edit a habit; history is preserved
- [x] Enable reminder → notification permission flow (grant and deny)
- [x] Reminder delivered at the scheduled minute; tapping it opens the app and clears it
- [x] Disable a reminder → its Android alarm is cancelled
- [x] Settings → Habit reminders master off cancels alarms; on re-schedules them
- [x] Discover add and Undo
- [x] Search, category filters, empty results
- [x] Actions sheet → delete with confirmation; completions removed
- [x] Statistics and calendar reflect real history
- [x] Theme light/dark/system applies instantly
- [x] First day of week toggles calendar layout
- [x] Haptics toggle persists
- [x] About screen and open-source licenses render
- [x] Reset preferences restores defaults, keeps habits
- [x] Clear all data empties the library and cancels alarms
- [x] Force-stop + relaunch: data persists
- [x] Compact 360×640 layout has no overflows (widget test)
- [x] No `FATAL`/`AndroidRuntime` entries in logcat during flows

## Release build & install

- [x] Build release APK (universal and split-per-abi) and AAB
- [x] Uninstall debug (signing key differs), install release APK
- [x] Release build launches under R8 without crashing
- [x] Create habit, complete it, open Statistics and Settings in the release build
- [x] `apksigner verify` shows the expected upload certificate

## Store metadata

- [ ] Privacy policy hosted at a public HTTPS URL and entered in Play Console
- [ ] Data safety form completed from `docs/data-safety.md`
- [ ] Content rating questionnaire completed
- [ ] Screenshots, feature graphic and icon exported
- [ ] Store listing text from `docs/play-store-listing.md`
- [ ] `version` bumped in `pubspec.yaml` for this upload

## Artifact sizes (1.0.0)

| Artifact | Size |
| --- | --- |
| `app-release.aab` | 52.0 MB |
| `app-release.apk` (universal, 3 ABIs) | 62.9 MB |
| `app-arm64-v8a-release.apk` | 23.4 MB |
| `app-armeabi-v7a-release.apk` | 21.1 MB |
| `app-x86_64-release.apk` | 24.8 MB |

Per-device install from Play is roughly the matching split APK plus Play-side compression.
