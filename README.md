# Mental Zen

A Flutter + Firebase mental wellness journal for the CSC 4360 Mobile Application Development final project. Team: Zachari Taylor and Jason Kim.

Mental Zen supports daily mood check-ins, a private journal, mood and tag insights, reminders, coping tools and privacy settings. It is for self-reflection, not medical diagnosis.

## Run on Android
1. Install Flutter 3.50.3 or newer compatible with the recorded Dart 3.14.3 toolchain, an Android SDK and JDK 17+.
2. Sign into the Firebase CLI as an authorized member of the team project, `mental-zen-team-2026`.
3. Download the local Android configuration (ignored by Git):
   ```powershell
   firebase apps:sdkconfig ANDROID 1:148488607219:android:749fa0115781b35a05ee86 --project mental-zen-team-2026 --out android/app/google-services.json
   flutter pub get
   flutter run
   ```
4. For Google login, register the SHA fingerprints of your debug signing certificate in the shared Firebase project and refresh the same configuration. Email/password is available as an alternative.
5. Build a demo APK with `flutter build apk --debug`. Verify it on an Android device or emulator before submission.

## Project structure
- `lib/features/`: screens for auth, check-ins, journal, home, insights, settings and toolkit.
- `lib/data/` and `lib/models/`: repository interfaces, Firestore paths, validation and state.
- `functions/`: callable cloud sentiment, scheduled weekly summaries, account deletion, and two Firestore write triggers.
- `firestore.rules` and `storage.rules`: owner-only rules. Insights are server-written.
- `evaluation/`: privacy-safe fixed dataset, baseline evaluator and live Firebase smoke test.
- `test/`: unit and widget tests.

## Verification (December 13, 2026)
- Flutter pub get: passed; analyzer: no errors or warnings with informational lint notices; Flutter tests: 60 passed.
- Node functions logic: 6 passed.
- Live Auth/Firestore: 16/16 checks including cleanup; `evaluation/live_firebase_result.txt`.
- Offline baseline: 82.5% Macro-F1 against 40 synthetic labels; `evaluation/baseline_result.txt`.
- Remote Config and Firestore rules/indexes deployed. Google authentication provider configured, but Android device sign-in remains to be verified.
- Cloud Storage and Cloud Functions require Blaze billing. No live cloud AI metric has been measured. Analytics and Crashlytics are wired for synthetic demo builds only; the dashboard still needs verification.

## Team documentation
- [Zachari setup and verification](docs/zachari_setup.md)
- [Jason setup](docs/jason_setup.md)
- [Demo guide](docs/final_demo_checklist.md)
- [AI usage log](AI_Usage_Log.md)
- [Jason's AI usage notes](docs/ai_usage_jason.md)

Do not commit service-account keys, real journal contents or personalized test data. Billing changes require the project owner’s approval. 


## Android build evidence
The Android debug APK was built successfully and its APK signature verified. See evaluation/apk_build_result.txt. The 180 MB build is over GitHub's normal per-file push cap; attach it to a GitHub release or other accessible download location rather than committing it to source. Device installation and launch still need verification because Windows emulator hardware acceleration was unavailable.
