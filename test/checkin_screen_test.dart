import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/features/checkin/checkin_screen.dart';
import 'package:mental_zen/models/checkin.dart';

Widget _app(FakeFirebaseFirestore db) => ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        uidProvider.overrideWithValue('testUser'),
      ],
      child: const MaterialApp(home: CheckinScreen()),
    );

void main() {
  testWidgets('saving without a mood shows an error and writes nothing', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('save')));
    await tester.tap(find.byKey(const ValueKey('save')));
    await tester.pump();

    expect(find.byKey(const ValueKey('error')), findsOneWidget);
    expect((await db.collection('users/testUser/checkins').get()).docs, isEmpty);
  });

  testWidgets('choosing a mood and tag saves today\'s check-in', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mood-4')));
    await tester.tap(find.text('sleep'));
    await tester.enterText(find.byKey(const ValueKey('note')), 'Slept well');
    await tester.ensureVisible(find.byKey(const ValueKey('save')));
    await tester.tap(find.byKey(const ValueKey('save')));
    await tester.pumpAndSettle();

    final doc = await db.doc('users/testUser/checkins/${dayKeyFor(DateTime.now())}').get();
    expect(doc.exists, isTrue);
    expect(doc.data()!['mood'], 4);
    expect(doc.data()!['tags'], ['sleep']);
    expect(doc.data()!['note'], 'Slept well');
  });

  testWidgets('an existing check-in for today is loaded for editing', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/testUser/checkins/${dayKeyFor(DateTime.now())}').set(Checkin(
          dayKey: dayKeyFor(DateTime.now()),
          mood: 2,
          tags: const ['exams'],
          note: 'finals',
          createdAt: DateTime.now(),
        ).toMap());

    await tester.pumpWidget(_app(db));
    await tester.pumpAndSettle();

    expect(find.text("Edit today's check-in"), findsOneWidget);
    expect(find.text('finals'), findsOneWidget);
  });
}
