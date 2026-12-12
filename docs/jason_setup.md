# Jason's features — setup and wiring

This covers navigation/theme, Mood Check-in, Journal (with offline sync and
photos), reminders, Coping Toolkit and Settings.

## 1. Dependencies (`pubspec.yaml`)

Add any of these that are not already in the project, then run `flutter pub get`.

```yaml
dependencies:
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.4
  firebase_storage: ^12.3.4
  firebase_messaging: ^15.1.3
  cloud_functions: ^5.1.3
  flutter_riverpod: ^2.6.1
  go_router: ^14.6.2
  flutter_local_notifications: ^17.2.4   # API used here is the 17.x one
  timezone: ^0.9.4
  image_picker: ^1.1.2
  url_launcher: ^6.3.1
  share_plus: ^10.1.4                    # uses Share.shareXFiles (10.x)

dev_dependencies:
  fake_cloud_firestore: ^3.1.0
```

If the Firebase packages in the project are already on newer major versions,
keep those and fix anything `flutter analyze` reports.

Tests import `package:mental_zen/...`. If the `name:` in `pubspec.yaml` is
different, find-and-replace `package:mental_zen/` in `test/`.

## 2. Wire it into `main.dart`

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  configureFirestoreOffline();                    // lib/data/firestore_setup.dart
  runApp(const ProviderScope(child: MentalZenApp()));
}

class MentalZenApp extends ConsumerStatefulWidget {
  const MentalZenApp({super.key});
  @override
  ConsumerState<MentalZenApp> createState() => _MentalZenAppState();
}

class _MentalZenAppState extends ConsumerState<MentalZenApp> {
  late final GoRouter _router = buildAppRouter(
    authChanges: FirebaseAuth.instance.authStateChanges(),
    isSignedIn: () => FirebaseAuth.instance.currentUser != null,
    signIn: (_) => const SignInScreen(),          // Zachari
    home: (_) => const HomeScreen(),              // Zachari
    insights: (_) => const InsightsScreen(),      // Zachari
    checkin: (_) => const CheckinScreen(),
    journalList: (_) => const JournalListScreen(),
    journalEditor: (_, id) => JournalEditorScreen(entryId: id),
    toolkit: (_) => const ToolkitScreen(),
    settings: (_) => const SettingsScreen(),
  );

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Mental Zen',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ref.watch(themeModeProvider),
        routerConfig: _router,
      );
}
```

Use `PlaceholderScreen('Home')` etc. for any screen that is not merged yet.

After sign-in, start reminders/FCM once (for example in the Home screen's
`initState`):

```dart
ref.read(reminderServiceProvider).init(FirebaseAuth.instance.currentUser!.uid);
```

From Home, open the check-in with `context.push(Routes.checkin)` and settings
with `context.push(Routes.settings)`.

## 3. Android setup

`android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<queries>
  <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
  <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="sms"/></intent>
</queries>
```

Inside `<application>` (needed by flutter_local_notifications for scheduled
reminders to survive reboot):

```xml
<receiver android:exported="false"
  android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false"
  android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter>
    <action android:name="android.intent.action.BOOT_COMPLETED"/>
    <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
  </intent-filter>
</receiver>
```

flutter_local_notifications 17 needs core library desugaring. In
`android/app/build.gradle(.kts)`: set `isCoreLibraryDesugaringEnabled = true`
under `compileOptions` and add
`coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` to
`dependencies`.

## 4. Firebase rules this code expects

Firestore: owner-only access under `users/{uid}/**` (Zachari's rules).
Storage (`storage.rules`):

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{uid}/photos/{file} {
      allow read, delete: if request.auth != null && request.auth.uid == uid;
      allow write: if request.auth != null && request.auth.uid == uid
                   && request.resource.size <= 5 * 1024 * 1024
                   && request.resource.contentType.matches('image/.*');
    }
  }
}
```

Settings → Delete account calls the callable Cloud Function `deleteAccount`
(Zachari's task), which should delete `users/{uid}` and its subcollections,
`users/{uid}/photos/*` in Storage, and the Auth user.

## 5. Check it

```bash
flutter pub get
flutter analyze
flutter test
```
