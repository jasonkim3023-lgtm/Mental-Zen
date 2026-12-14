# Zachari Taylor — Mental Zen integration
Base: Jason Kim's main at f6f9a30. No remote branch was pushed. The app's tracked main.dart was still a Flutter counter; this contribution replaces it with the real auth-guarded router and Jason’s existing screens. It does not replace his repositories, settings, toolkit, photos or check-in UI.

## Run the project
1. Use Flutter with Dart >=3.13.7 as pinned by Jason's pubspec and lockfile. Run flutter pub get, flutter analyze, flutter test.
2. Select the team's Firebase project (do not create a second production project). Enable Email/Password Authentication and Firestore. For Android use the application ID com.mentalzen.mental_zen. For local development pass --dart-define=FIREBASE_PROJECT_ID=... --dart-define=FIREBASE_APP_ID=... --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_STORAGE_BUCKET=... to flutter run, or use the team's native Firebase configuration. Firebase client config is not a server credential; never include service-account JSON.
3. Install Firebase CLI and Java (for emulators); from the root run firebase emulators:exec --project demo-mental-zen --only firestore "npm --prefix functions run test:rules" after npm install in functions. Run npm --prefix functions test for pure logic.
4. Review and deploy only with teammate/project-owner approval: firebase deploy --only firestore:rules,firestore:indexes,storage,functions --project YOUR_PROJECT. Cloud Functions and scheduler need billing; enable Natural Language API and grant runtime service account appropriate Natural Language API permissions. No key is embedded. Check region (default us-central1), quota and budgets.
5. The Firebase app options, emulator, cloud deployment, Storage, FCM and platform notification setup are not verified here. Follow docs/jason_setup.md for native notification configuration.

## Data contract
- users/{uid}: optional createdAt, displayName, theme, reminderTime, remindersEnabled, aiOptIn, fcmToken, fcmUpdatedAt. Missing consent is false.
- checkins/{yyyy-MM-dd}: mood int 1–5, canonical tags list <=10, note <=500, createdAt. Day key equals document ID. Client validates before offline queue.
- entries/{id}: Jason's fields plus baselineScore (-1..1), riskFlag, aiScore (nullable). Save always recalculates local fields and clears stale cloud score. Cloud score only set by server; clients can invalidate with null.
- insights/{weekKey}: server only write; client owner read. Scheduled function summarizes completed UTC weeks using day keys. Local view uses rolling seven days, works offline; 7/30-day chart separately selects a window. Weekly summaries are association-based, never clinical.
- copingPrompts/{id}: public read, no client writes. Toolkit is bundled for offline use.
- users/{uid}/photos/{entryId}.{ext}: owner only, image MIME, <=5MB.

## Demo sequence
Register using a test account, sign out, sign in, and verify protected route redirect and reset request. Create four check-ins on separate days (emulator seed or device dates), two with sleep (4/5), two with exams (1/2). See positive/negative mean difference. Verify sparse state with fewer than four. Write a positive journal, edit to negation, and view baseline. Check opt-in in Settings, invoke cloud analysis, then switch off; disconnect for fallback. Synthetic risk fixture should immediately display the existing Toolkit safety card, regardless of AI, and cloud calls reject high-risk text. Test only with synthetic data. Safety check is approximate, never a substitute for professional support.

## Evaluation
Run from repository root: dart evaluation/evaluate.dart. Optional second argument file (first CLI argument) is JSON keyed by synthetic ID with real API score from consented, non-risk examples; the script reports comparable-subset baseline and AI Macro-F1. No actual private journals should be used. Cloud results have not been collected. See evaluation/baseline_result.txt for actual run.

## Remaining proposal gaps
Flutter pub get actually failed in this environment: Dart 3.13.2 is below the existing repository constraint 3.13.7; Flutter suggested 3.50.3. No Flutter tests/analyzer could run. Emulator, deployment, native device/notification and live AI validation also require compatible environment and credentials. No remote config, analytics, Crashlytics, onboarding, persistent hide or feedback UX, or full device demo was added. The weekly batch writes baseline summaries; the rolling local screen performs the tag inference and the cloud callable analyzes an individual entry by explicit request. Scheduled weekly notification delivery is not implemented by this contribution. The fixed safety pattern is limited (false positives/negatives possible). No metric from cloud or deployment is claimed.

## Shared Firebase project
Project ID: mental-zen-team-2026. Android package: com.mentalzen.mental_zen.
After signing into the Firebase CLI with your team account, download the Android client configuration:
```sh
firebase apps:sdkconfig ANDROID 1:148488607219:android:749fa0115781b35a05ee86 --project mental-zen-team-2026 --out android/app/google-services.json
```
The Android Google Services Gradle plugin is set up; the downloaded local file is intentionally ignored. Do not commit service-account keys. Firebase Functions and Storage deployment are separate from Android registration and may require billing.

## Final verification (December 13)
- Firebase project: mental-zen-team-2026. Both team members have project access; Email/Password and Google providers enabled. Firestore rules/indexes and Remote Config were deployed successfully.
- Use Flutter 3.50.3 / Dart 3.14.3. Flutter analyze --no-fatal-infos --no-fatal-warnings returned 0 with informational items only. All 60 Flutter tests passed. Node logic: 6/6. Live Firebase REST: 16/16, including cleanup; see evaluation/live_firebase_result.txt.
- Google Sign-In: each Android developer must register the SHA-1 and SHA-256 fingerprints of their own signing certificate and retrieve a fresh google-services.json. Google provider was enabled and the current debug SHA fingerprints were registered; an actual Android sign-in still needs a device test.
- Remote Config: toggle cloud_ai_enabled in the console. Relaunch after the fetch interval (five minutes). On-device sentiment always remains available; cloud calls still require consent.
- Demo telemetry is off by default. To demonstrate Analytics/Crashlytics, use a dedicated synthetic-data build with --dart-define=MENTAL_ZEN_DEMO_TELEMETRY=true. Link Analytics in the Firebase console, then demonstrate named events and the Settings test-crash action. Do not use real journals in that build. Dashboard evidence has not been captured.
- Storage and Functions are not deployed on Spark. Upgrade billing only if the owner approves. The Functions source contains scheduled, callable and two Firestore write triggers. No cloud AI F1 is claimed.
