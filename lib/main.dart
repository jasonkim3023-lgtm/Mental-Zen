import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_router.dart';
import 'app/app_theme.dart';
import 'data/firestore_setup.dart';
import 'data/demo_telemetry.dart';
import 'features/auth/sign_in_screen.dart';
import 'features/home/home_screen.dart';
import 'features/insights/insights_screen.dart';
import 'features/checkin/checkin_screen.dart';
import 'features/journal/journal_list_screen.dart';
import 'features/journal/journal_editor_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/toolkit/toolkit_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    const project = String.fromEnvironment('FIREBASE_PROJECT_ID');
    if (project.isEmpty) {
      await Firebase.initializeApp();
    } else {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
          appId: String.fromEnvironment('FIREBASE_APP_ID'),
          messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
          projectId: project,
          storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
        ),
      );
    }
    configureFirestoreOffline();
    await DemoTelemetry.initialize();
    runApp(const ProviderScope(child: MentalZenApp()));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Firebase setup required. See docs/zachari_setup.md.'),
          ),
        ),
      ),
    );
  }
}

class MentalZenApp extends ConsumerStatefulWidget {
  const MentalZenApp({super.key});
  @override
  ConsumerState<MentalZenApp> createState() => _MentalZenAppState();
}

class _MentalZenAppState extends ConsumerState<MentalZenApp> {
  late final router = buildAppRouter(
    authChanges: FirebaseAuth.instance.authStateChanges(),
    isSignedIn: () => FirebaseAuth.instance.currentUser != null,
    signIn: (_) => const SignInScreen(),
    home: (_) => const HomeScreen(),
    insights: (_) => const InsightsScreen(),
    checkin: (_) => const CheckinScreen(),
    journalList: (_) => const JournalListScreen(),
    journalEditor: (_, id) => JournalEditorScreen(entryId: id),
    toolkit: (_) => const ToolkitScreen(),
    settings: (_) => const SettingsScreen(),
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Mental Zen',
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: ref.watch(themeModeProvider),
    routerConfig: router,
  );
}
