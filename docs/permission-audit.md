# Permission & Manifest Audit — HabitFlow

Verified against the signed release APK with `aapt2 dump permissions` and
`aapt dump badging`.

## Identity

| Field | Value |
| --- | --- |
| Package | `com.habitflow.tracker` |
| Version | 1.0.0 (code 1) |
| minSdk | 24 |
| targetSdk / compileSdk | 36 |
| Label | HabitFlow |
| Native ABIs (universal APK) | arm64-v8a, armeabi-v7a, x86_64 |

## Declared permissions

| Permission | Type | Why it exists |
| --- | --- | --- |
| `android.permission.POST_NOTIFICATIONS` | Runtime (Android 13+) | Show optional habit reminders |
| `android.permission.RECEIVE_BOOT_COMPLETED` | Normal | Re-schedule pending reminder alarms after reboot |
| `android.permission.VIBRATE` | Normal | Notification vibration on supported devices |
| `com.habitflow.tracker.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | Signature (auto) | Protects the library's non-exported dynamic receiver |

### Permissions intentionally NOT requested

| Permission | Reason |
| --- | --- |
| `android.permission.INTERNET` | App is fully offline; cannot send data even if compromised |
| `android.permission.SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` | Reminders are inexact by design; avoids special-access friction |
| Location, contacts, camera, microphone, storage | Not used |

## App components

- `MainActivity` — single Flutter activity (`exported=true`, launcher intent)
- `ScheduledNotificationReceiver` / boot receiver — from `flutter_local_notifications`,
  `exported=false`
- No content providers, services, or exported receivers beyond the launcher activity

## Backup & data extraction

| Setting | Value |
| --- | --- |
| `android:allowBackup` | `false` |
| `android:fullBackupContent` | not used |
| `android:dataExtractionRules` | restrictive rules file; cloud backup disabled |

This prevents habit data from being copied into Google backup by the app, matching the
privacy policy.

## Verification commands

```bash
SDK=${ANDROID_HOME:-$HOME/Library/Android/sdk}
AAPT=$SDK/build-tools/$(ls $SDK/build-tools | sort -V | tail -1)/aapt
"$AAPT" dump permissions build/app/outputs/flutter-apk/app-release.apk
"$AAPT" dump badging build/app/outputs/flutter-apk/app-release.apk | head
```

Expected: exactly the permissions in the table above, and no `INTERNET`.
