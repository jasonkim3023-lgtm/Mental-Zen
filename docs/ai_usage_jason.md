# AI usage — Jason Kim

Copy this entry into `AI_Usage_Log.md`.

| Date | Tool | What it was used for | Accepted / changed / rejected | How I verified it |
|------|------|----------------------|-------------------------------|-------------------|
| 2026-12-09 | Claude (Opus 5.5) | Drafted my features: theme + go_router shell, check-in and journal models/validation, Firestore repositories with offline persistence, Mood Check-in, Journal list/editor, photo attachments, reminders (local notifications + FCM token), Coping Toolkit, Settings (export, delete account), unit/widget tests and these docs. Code was split into one commit per feature. | _Fill in: what you kept, what you changed (and why), what you removed._ | _Fill in: `flutter analyze` result, `flutter test` result, offline demo script run on device (date/device)._ |

Notes:
- The AI could not compile or run the code (no Flutter SDK in its
  environment), so every file was checked by running `flutter analyze` and
  `flutter test` locally before pushing.
- Be ready to explain and change live: why check-ins use the date as the
  document id (one per day, no offline duplicates), why saves are not awaited
  (offline writes only complete on reconnect), and how `BreathingCycle`
  computes phases.
