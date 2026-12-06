# Google Play Store Listing — HabitFlow

## App identity

| Field | Value |
| --- | --- |
| App name | HabitFlow — Quiet Habit Tracker |
| Package | `com.habitflow.tracker` |
| Version | 1.0.0 (versionCode 1) |
| Category | Health & Fitness (alternative: Lifestyle) |
| Pricing | Free |
| Contains ads | No |
| In-app purchases | No |
| Requires network | No |

## Short description (80 characters max)

```
A calm, offline habit tracker. No account, no ads, no noise.
```

## Full description

```
HabitFlow is a quiet place to keep the small things you choose to do every day.

No sign-up. No ads. No cloud. Your habits stay in a private database on your phone.

WHAT YOU GET

• A clear daily dashboard with your completion ring, streaks and a seven-day strip
• A habit library with search and category filters
• One optional reminder per habit, scheduled by your device
• Statistics: current and best streaks, consistency, and a monthly heatmap
• A calendar of everything you have completed
• A bundled Discover catalogue of starter habits — no connection needed
• Light, dark and system themes, Monday or Sunday week start, optional haptics

BUILT TO BE QUIET

HabitFlow has no account system and does not request the internet permission, so your
habit data cannot leave your phone. There are no analytics or advertising SDKs.

Reminders are scheduled locally by Android. Turning a reminder off, disabling reminders, or
deleting a habit cancels its scheduled notifications. You can delete a single habit or clear
all data at any time from Settings.

SMALL ON PURPOSE

HabitFlow is designed to do one thing well: help you show up for the habits that matter,
without turning your progress into someone else's data.
```

## Graphics checklist

| Asset | Requirement | Notes |
| --- | --- | --- |
| App icon | 512×512 PNG, 32-bit | Adaptive icon already defined; export from `assets/icon/` |
| Feature graphic | 1024×500 PNG/JPEG | Capture light theme dashboard |
| Phone screenshots | 2–8, 16:9 or 9:16 | Home, Habits, Statistics, Calendar, Discover, Settings, dark theme |
| Tablet screenshots | Optional | App is phone-first; not required |

Suggested screenshot order:

1. Home dashboard with a few completed habits (light)
2. Habit library
3. Statistics with streaks and heatmap
4. Calendar history
5. Discover catalogue
6. Settings (privacy copy visible)
7. Home in dark theme

## Content rating questionnaire (expected answers)

- Violence, sexuality, language, controlled substances: **No**
- User-generated content or social features: **No**
- Shares location: **No**
- Purchases: **No**
- Ads: **No**

Expected outcome: rated for everyone / 3+.

## Data safety

See [`data-safety.md`](data-safety.md) for the exact Play Console answers.

## Privacy policy URL

Host [`privacy-policy.md`](privacy-policy.md) at a public HTTPS URL and supply it in Play
Console. The same policy text is available in-app under **Settings → About & privacy**.

## Release notes (first release)

```
First release of HabitFlow.

• Offline daily habit tracking with streaks and a weekly strip
• Habit library with search, filters and Discover suggestions
• Optional local reminders
• Statistics, calendar history, light/dark themes
• No account, no ads, no network access
```
