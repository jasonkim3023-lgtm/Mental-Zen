# Final demo checklist (20–25 minutes)

## Before recording
- Confirm both members can open the shared Firebase project. Push the final branch and have Jason review the PR.
- Use a synthetic demo account. Install and launch the APK on an Android device/emulator, and check that it opens to Mental Zen, not a setup error.
- Configure Google login SHA fingerprints for the signing certificate. Use email/password if the device flow fails, and disclose that limitation.
- Prepare four or more synthetic check-ins on different days; two tags should be associated with higher mood and another with lower mood.
- Prepare Firebase console Auth, Firestore, Remote Config, and the actual test logs. Never show an API key, token or private entry.
- Check the course site for the two required topic-specific presentation questions; the printed PDF collapses those prompts. Add actual answers to the slides or speaker notes.
- If Spark remains active, explicitly disclose cloud Storage/Functions are not deployed. Do not describe a mock or emulator result as production.

## Recording plan
| Time | Presenter | Demonstration |
|---|---|---|
| 0:00–2:00 | Both | Introduce problem, scope, division of work and architecture. |
| 2:00–6:00 | Zachari | Register, sign in, protected routes, wrong credentials, Firebase console; explain owner-only rules and live 16/16 integration result. |
| 6:00–12:00 | Jason | Capture mood, create/edit/search journal, show toolkit, settings and reminder controls. Test an invalid input and offline/reconnect behavior. Show photos only if Storage verified. |
| 12:00–17:00 | Zachari | Zen Lens baseline, negation, weekly mood/tag analysis, sparse data, crisis resources. Toggle Remote Config and demonstrate opt-in fallback. Report actual 82.5% Macro-F1 and limitations. |
| 17:00–20:00 | Both | Show Functions source, Firebase deployed services, Analytics/Crashlytics only if verified, 60 Flutter tests and 6 Node tests. |
| 20:00–23:00 | Both | Each explains one owned behavior and modifies it live, answers required questions, explains AI assistance and next steps. |

## Reproducible commands
- `flutter pub get`
- `flutter analyze --no-fatal-infos --no-fatal-warnings` (informational lints remain)
- `flutter test --reporter expanded`
- `node --test functions/logic.test.js`
- `node evaluation/live_firebase_smoke.cjs` (creates and cleans only synthetic accounts/docs)
- `dart evaluation/evaluate.dart`
- `flutter build apk --debug`
- For dedicated synthetic telemetry demo: `flutter run --dart-define=MENTAL_ZEN_DEMO_TELEMETRY=true` (configure Analytics integration; only demo events and generic crash diagnostics). 
- Optional paid deployment, only after owner enables Blaze: review Functions, configure Storage, enable Natural Language API and set budget alerts before deployment.

## Submit
- GitHub link and tested APK in or linked from repository
- Slide deck
- Accessible video URL (verify with an account that has no special permissions)
- Completed work and test evidence, AI usage disclosures for both members
- Sprint tracker and linked issues/PR reviews, honest disclosure of late or incomplete work

