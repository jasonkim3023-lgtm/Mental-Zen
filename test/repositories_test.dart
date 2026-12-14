import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/data/checkin_repository.dart';
import 'package:mental_zen/data/journal_repository.dart';
import 'package:mental_zen/models/checkin.dart';
import 'package:mental_zen/models/journal_entry.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() => db = FakeFirebaseFirestore());

  group('CheckinRepository', () {
    test('saving twice on the same day keeps one document', () async {
      final repo = CheckinRepository(db, 'userA');
      final day = DateTime(2026, 12, 9, 9);
      await repo.save(
        Checkin(
          dayKey: dayKeyFor(day),
          mood: 2,
          tags: const [],
          note: '',
          createdAt: day,
        ),
      );
      await repo.save(
        Checkin(
          dayKey: dayKeyFor(day),
          mood: 4,
          tags: const ['sleep'],
          note: '',
          createdAt: day,
        ),
      );

      final docs = await db.collection('users/userA/checkins').get();
      expect(docs.docs.length, 1);
      expect(docs.docs.single.data()['mood'], 4);
    });

    test('invalid mood is rejected before writing', () async {
      final repo = CheckinRepository(db, 'userA');
      expect(
        () => repo.save(
          Checkin(
            dayKey: '2026-12-09',
            mood: 9,
            tags: const [],
            note: '',
            createdAt: DateTime(2026),
          ),
        ),
        throwsArgumentError,
      );
      expect((await db.collection('users/userA/checkins').get()).docs, isEmpty);
    });

    test('data is scoped per user', () async {
      await CheckinRepository(db, 'userA').save(
        Checkin(
          dayKey: '2026-12-09',
          mood: 3,
          tags: const [],
          note: '',
          createdAt: DateTime(2026),
        ),
      );
      expect((await CheckinRepository(db, 'userB').exportAll()), isEmpty);
    });
  });

  group('JournalRepository', () {
    JournalEntry entry(String id, String body) => JournalEntry(
      id: id,
      title: '',
      body: body,
      tags: const ['exams'],
      createdAt: DateTime(2026, 12, 9),
      updatedAt: DateTime(2026, 12, 9),
    );

    test('create, update, delete', () async {
      final repo = JournalRepository(db, 'userA');
      final id = repo.newId();
      await repo.save(entry(id, 'first'));
      await repo.save(entry(id, 'edited'));
      expect((await repo.get(id))!.body, 'edited');

      await repo.delete(id);
      expect(await repo.get(id), isNull);
    });

    test(
      'saving the same id twice never duplicates (offline replay)',
      () async {
        final repo = JournalRepository(db, 'userA');
        final id = repo.newId();
        await repo.save(entry(id, 'hello'));
        await repo.save(entry(id, 'hello'));
        expect(
          (await db.collection('users/userA/entries').get()).docs.length,
          1,
        );
      },
    );

    test(
      'save recalculates Zen Lens scores and invalidates stale cloud score',
      () async {
        final repo = JournalRepository(db, 'userA');
        final id = repo.newId();
        await repo.save(entry(id, 'hello'));
        await db.doc('users/userA/entries/$id').update({'baselineScore': 0.5});
        await repo.save(entry(id, 'hello again'));
        final data = (await db.doc('users/userA/entries/$id').get()).data()!;
        expect(data['baselineScore'], 0);
        expect(data['body'], 'hello again');
      },
    );

    test('empty body is rejected', () {
      final repo = JournalRepository(db, 'userA');
      expect(() => repo.save(entry(repo.newId(), '  ')), throwsArgumentError);
    });

    test('watchAll lists newest first', () async {
      final repo = JournalRepository(db, 'userA');
      await repo.save(
        JournalEntry(
          id: 'old',
          title: '',
          body: 'old',
          tags: const [],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      await repo.save(
        JournalEntry(
          id: 'new',
          title: '',
          body: 'new',
          tags: const [],
          createdAt: DateTime(2026, 12, 8),
          updatedAt: DateTime(2026, 12, 8),
        ),
      );
      final list = await repo.watchAll().first;
      expect(list.map((e) => e.entry.id).toList(), ['new', 'old']);
    });
  });
}
