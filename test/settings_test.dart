import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/features/settings/data_export.dart';
import 'package:mental_zen/features/settings/settings_screen.dart';

void main() {
  group('buildExportJson', () {
    test('includes data, converts timestamps, drops the FCM token', () {
      final json = buildExportJson(
        uid: 'u1',
        profile: {'theme': 'dark', 'fcmToken': 'secret-token'},
        checkins: [
          {'id': '2026-12-09', 'mood': 4, 'createdAt': Timestamp.fromDate(DateTime(2026, 12, 9))}
        ],
        entries: [
          {'id': 'e1', 'body': 'hi', 'tags': ['exams']}
        ],
        exportedAt: DateTime(2026, 12, 10),
      );
      final map = jsonDecode(json) as Map<String, dynamic>;
      expect(map['userId'], 'u1');
      expect(map['profile'], {'theme': 'dark'});
      expect(json.contains('secret-token'), isFalse);
      expect(map['checkins'][0]['createdAt'], DateTime(2026, 12, 9).toIso8601String());
      expect(map['journalEntries'][0]['tags'], ['exams']);
    });

    test('empty account still exports valid JSON', () {
      final map = jsonDecode(buildExportJson(uid: 'u1', profile: {}, checkins: [], entries: []));
      expect(map['checkins'], isEmpty);
      expect(map['journalEntries'], isEmpty);
    });
  });

  group('SettingsScreen', () {
    Widget app(FakeFirebaseFirestore db) => ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(db),
            uidProvider.overrideWithValue('testUser'),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        );

    testWidgets('AI opt-in switch saves to the user document', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('users/testUser').set({'aiOptIn': false});
      await tester.pumpWidget(app(db));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('ai-switch')));
      await tester.pumpAndSettle();
      expect((await db.doc('users/testUser').get()).data()!['aiOptIn'], isTrue);
    });

    testWidgets('theme picker saves the theme', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('users/testUser').set({});
      await tester.pumpWidget(app(db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect((await db.doc('users/testUser').get()).data()!['theme'], 'dark');
    });

    testWidgets('delete button stays disabled until DELETE is typed', (tester) async {
      final db = FakeFirebaseFirestore();
      await db.doc('users/testUser').set({});
      await tester.pumpWidget(app(db));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.byKey(const ValueKey('delete-account')), 100);
      await tester.tap(find.byKey(const ValueKey('delete-account')));
      await tester.pumpAndSettle();

      FilledButton button() =>
          tester.widget<FilledButton>(find.byKey(const ValueKey('delete-confirm')));
      expect(button().onPressed, isNull);

      await tester.enterText(find.byKey(const ValueKey('delete-confirm-text')), 'delete');
      await tester.pump();
      expect(button().onPressed, isNull); // must match exactly

      await tester.enterText(find.byKey(const ValueKey('delete-confirm-text')), 'DELETE');
      await tester.pump();
      expect(button().onPressed, isNotNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
  });
}
