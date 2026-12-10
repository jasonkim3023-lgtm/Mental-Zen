import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/data/providers.dart';
import 'package:mental_zen/features/journal/journal_editor_screen.dart';
import 'package:mental_zen/features/journal/journal_list_screen.dart';
import 'package:mental_zen/models/journal_entry.dart';

Widget _wrap(FakeFirebaseFirestore db, Widget child) => ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        uidProvider.overrideWithValue('testUser'),
      ],
      // Push the screen on top of a home route so pop() has somewhere to go.
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => child)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _seed(FakeFirebaseFirestore db, String id, String body, List<String> tags) =>
    db.doc('users/testUser/entries/$id').set(JournalEntry(
          id: id,
          title: '',
          body: body,
          tags: tags,
          createdAt: DateTime(2026, 12, 9),
          updatedAt: DateTime(2026, 12, 9),
        ).toMap());

void main() {
  testWidgets('empty journal shows an empty state', (tester) async {
    await tester.pumpWidget(_wrap(FakeFirebaseFirestore(), const JournalListScreen()));
    await _open(tester);
    expect(find.textContaining('No entries yet'), findsOneWidget);
  });

  testWidgets('search filters entries by tag', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, 'a', 'Studied all night', ['exams']);
    await _seed(db, 'b', 'Went for a run', ['exercise']);
    await tester.pumpWidget(_wrap(db, const JournalListScreen()));
    await _open(tester);

    expect(find.text('Studied all night'), findsOneWidget);
    expect(find.text('Went for a run'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('search')), 'exercise');
    await tester.pumpAndSettle();
    expect(find.text('Studied all night'), findsNothing);
    expect(find.text('Went for a run'), findsOneWidget);
  });

  testWidgets('editor rejects an empty body', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(_wrap(db, const JournalEditorScreen()));
    await _open(tester);

    await tester.ensureVisible(find.byKey(const ValueKey('save-entry')));
    await tester.tap(find.byKey(const ValueKey('save-entry')));
    await tester.pumpAndSettle();

    expect(find.text('Write something before saving.'), findsOneWidget);
    expect((await db.collection('users/testUser/entries').get()).docs, isEmpty);
  });

  testWidgets('editor creates a new entry', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(_wrap(db, const JournalEditorScreen()));
    await _open(tester);

    await tester.enterText(find.byKey(const ValueKey('body')), 'Feeling calmer today');
    await tester.ensureVisible(find.byKey(const ValueKey('save-entry')));
    await tester.tap(find.byKey(const ValueKey('save-entry')));
    await tester.pumpAndSettle();

    final docs = (await db.collection('users/testUser/entries').get()).docs;
    expect(docs.length, 1);
    expect(docs.single.data()['body'], 'Feeling calmer today');
  });

  testWidgets('delete asks for confirmation, then removes the entry', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, 'x', 'Delete me', []);
    await tester.pumpWidget(_wrap(db, const JournalEditorScreen(entryId: 'x')));
    await _open(tester);

    await tester.tap(find.byKey(const ValueKey('delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this entry?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect((await db.doc('users/testUser/entries/x').get()).exists, isFalse);
  });
}
