import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/features/toolkit/breathing_cycle.dart';
import 'package:mental_zen/features/toolkit/toolkit_screen.dart';

void main() {
  group('BreathingCycle', () {
    const cycle = BreathingCycle();

    test('phases change every 4 seconds', () {
      expect(cycle.phaseAt(0), BreathPhase.inhale);
      expect(cycle.phaseAt(3), BreathPhase.inhale);
      expect(cycle.phaseAt(4), BreathPhase.holdIn);
      expect(cycle.phaseAt(8), BreathPhase.exhale);
      expect(cycle.phaseAt(12), BreathPhase.holdOut);
      expect(cycle.phaseAt(16), BreathPhase.inhale); // wraps
    });

    test('seconds left counts down 4..1', () {
      expect([0, 1, 2, 3].map(cycle.secondsLeftAt).toList(), [4, 3, 2, 1]);
    });

    test('cycles done', () {
      expect(cycle.cyclesDone(15), 0);
      expect(cycle.cyclesDone(16), 1);
      expect(cycle.cyclesDone(64), 4);
    });

    test('fill grows on inhale and shrinks on exhale', () {
      expect(cycle.fillAt(0), 0.0);
      expect(cycle.fillAt(2), 0.5);
      expect(cycle.fillAt(5), 1.0);
      expect(cycle.fillAt(10), 0.5);
      expect(cycle.fillAt(13), 0.0);
    });
  });

  Widget app(FakeFirebaseFirestore db) => ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          uidProvider.overrideWithValue('testUser'),
        ],
        child: const MaterialApp(home: ToolkitScreen()),
      );

  testWidgets('crisis resources are always visible', (tester) async {
    await tester.pumpWidget(app(FakeFirebaseFirestore()));
    expect(find.byKey(const ValueKey('call-988')), findsOneWidget);
  });

  testWidgets('breathing timer starts and stops', (tester) async {
    await tester.pumpWidget(app(FakeFirebaseFirestore()));
    await tester.tap(find.byKey(const ValueKey('tool-breathing')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('breath-toggle')));
    await tester.pump();
    expect(find.text('Breathe in'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Hold'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('breath-toggle')));
    await tester.pump();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('grounding walks through 5 steps', (tester) async {
    await tester.pumpWidget(app(FakeFirebaseFirestore()));
    await tester.tap(find.byKey(const ValueKey('tool-grounding')));
    await tester.pumpAndSettle();

    expect(find.text(kGroundingSteps.first), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('grounding-next')));
      await tester.pump();
    }
    expect(find.text(kGroundingSteps.last), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('gratitude saves a tagged journal entry', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(app(db));
    await tester.tap(find.byKey(const ValueKey('tool-gratitude')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('gratitude-text')), 'My roommate made dinner');
    await tester.tap(find.byKey(const ValueKey('gratitude-save')));
    await tester.pumpAndSettle();

    final docs = (await db.collection('users/testUser/entries').get()).docs;
    expect(docs.length, 1);
    expect(docs.single.data()['tags'], ['gratitude']);
  });
}
