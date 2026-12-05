# Play Console Data Safety Answers — HabitFlow

HabitFlow stores data locally and does not transmit it. The answers below match the app's
actual behaviour: no `INTERNET` permission, no analytics/ads SDKs, no accounts.

## Section 1 — Data collection and sharing

**Does your app collect or share any of the required user data types?**
Answer: **No**

Because nothing leaves the device and no third party receives data, there is no collected or
shared data to declare. Habit names, notes, completion dates and preferences are stored only
in the app's private local storage.

> If Play's reviewer expects local-only storage to be described, use the Data safety "Data
> is processed ephemerally / not collected" guidance: data is stored on-device and is never
> transmitted off the device.

## Section 2 — Security practices

| Question | Answer |
| --- | --- |
| Is data encrypted in transit? | Not applicable — the app has no network access |
| Can users request data deletion? | Yes — in-app: delete a habit, or Settings → Clear all data; also uninstall |
| Does the app follow the Families policy? | The app is not directed at children; it collects no data |
| Independent security review? | No |

## Section 3 — Data types (all should be "not collected")

- Personal info: Not collected
- Financial info: Not collected
- Health and fitness: Not collected (habit tracking is app-local; no health data is
  transmitted or shared)
- Messages: Not collected
- Photos and videos: Not collected
- Audio: Not collected
- Files and docs: Not collected
- Calendar: Not collected
- Contacts: Not collected
- App activity: Not collected
- Web browsing: Not collected
- App info and performance (crash logs, diagnostics): Not collected
- Device or other IDs: Not collected
- Location: Not collected

## Section 4 — Notes for reviewers

- The manifest requests only `POST_NOTIFICATIONS`, `VIBRATE` and `RECEIVE_BOOT_COMPLETED`
  (plus the Android-generated non-exported receiver permission).
- The app does not request `android.permission.INTERNET`.
- Backup and data-extraction are disabled for app data (`allowBackup=false`,
  `dataExtractionRules`).
- See [`permission-audit.md`](permission-audit.md).
