import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'scaffold_with_nav.dart';

/// Route paths used across the app.
class Routes {
  Routes._();
  static const signIn = '/sign-in';
  static const home = '/home';
  static const checkin = '/home/checkin';
  static const settings = '/home/settings';
  static const journal = '/journal';
  static const journalNew = '/journal/new';
  static String journalEdit(String id) => '/journal/edit/$id';
  static const insights = '/insights';
  static const toolkit = '/toolkit';
}

/// Builds the app router.
///
/// Screens owned by other team members (sign-in, home, insights) are passed
/// in as builders, so this file does not depend on their class names.
/// Screens that are not merged yet can use [PlaceholderScreen].
///
/// [authChanges] should be `FirebaseAuth.instance.authStateChanges()` and
/// [isSignedIn] should read `FirebaseAuth.instance.currentUser != null`.
GoRouter buildAppRouter({
  required Stream<Object?> authChanges,
  required bool Function() isSignedIn,
  required WidgetBuilder signIn,
  required WidgetBuilder home,
  required WidgetBuilder insights,
  required WidgetBuilder checkin,
  required WidgetBuilder journalList,
  required Widget Function(BuildContext, String? entryId) journalEditor,
  required WidgetBuilder toolkit,
  required WidgetBuilder settings,
}) {
  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: StreamListenable(authChanges),
    redirect: (context, state) {
      final signedIn = isSignedIn();
      final onSignIn = state.matchedLocation == Routes.signIn;
      if (!signedIn && !onSignIn) return Routes.signIn;
      if (signedIn && onSignIn) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.signIn, builder: (c, s) => signIn(c)),
      StatefulShellRoute.indexedStack(
        builder: (c, s, shell) => ScaffoldWithNav(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.home,
              builder: (c, s) => home(c),
              routes: [
                GoRoute(path: 'checkin', builder: (c, s) => checkin(c)),
                GoRoute(path: 'settings', builder: (c, s) => settings(c)),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.journal,
              builder: (c, s) => journalList(c),
              routes: [
                GoRoute(path: 'new', builder: (c, s) => journalEditor(c, null)),
                GoRoute(
                  path: 'edit/:id',
                  builder: (c, s) => journalEditor(c, s.pathParameters['id']),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.insights, builder: (c, s) => insights(c)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.toolkit, builder: (c, s) => toolkit(c)),
          ]),
        ],
      ),
    ],
  );
}

/// Turns a stream (auth changes) into a Listenable for GoRouter refreshes.
class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Temporary screen for routes whose real screen is not merged yet.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text('$title — coming soon')),
      );
}
