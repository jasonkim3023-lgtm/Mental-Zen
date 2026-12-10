import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/models/checkin.dart';
import 'package:mental_zen/models/journal_entry.dart';

void main() {
  group('dayKeyFor', () {
    test('pads month and day', () {
      expect(dayKeyFor(DateTime(2026, 3, 7, 22, 15)), '2026-03-07');
    });
    test('same day gives same key (one check-in per day)', () {
      expect(dayKeyFor(DateTime(2026, 12, 9, 0, 1)), dayKeyFor(DateTime(2026, 12, 9, 23, 59)));
    });
  });

  group('CheckinValidator', () {
    test('valid input passes', () {
      expect(CheckinValidator.validate(mood: 4, tags: ['sleep'], note: 'ok'), isNull);
    });
    test('missing mood is rejected', () {
      expect(CheckinValidator.validate(mood: null, tags: [], note: ''), isNotNull);
    });
    test('boundary moods 1 and 5 are valid, 0 and 6 are not', () {
      expect(CheckinValidator.mood(1), isNull);
      expect(CheckinValidator.mood(5), isNull);
      expect(CheckinValidator.mood(0), isNotNull);
      expect(CheckinValidator.mood(6), isNotNull);
    });
    test('more than 10 tags is rejected, exactly 10 is ok', () {
      expect(CheckinValidator.tags(List.generate(10, (i) => 't$i')), isNull);
      expect(CheckinValidator.tags(List.generate(11, (i) => 't$i')), isNotNull);
    });
    test('note over 500 characters is rejected, 500 is ok', () {
      expect(CheckinValidator.note('a' * 500), isNull);
      expect(CheckinValidator.note('a' * 501), isNotNull);
    });
  });

  group('Checkin map round trip', () {
    test('toMap/fromMap keeps values', () {
      final c = Checkin(
        dayKey: '2026-12-09',
        mood: 2,
        tags: const ['exams'],
        note: 'stressed',
        createdAt: DateTime(2026, 12, 9, 10),
      );
      final back = Checkin.fromMap(c.toMap());
      expect(back.mood, 2);
      expect(back.tags, ['exams']);
      expect(back.dayKey, '2026-12-09');
      expect(back.createdAt, DateTime(2026, 12, 9, 10));
    });
    test('fromMap tolerates missing fields', () {
      final c = Checkin.fromMap({});
      expect(c.mood, 3);
      expect(c.tags, isEmpty);
    });
  });

  group('JournalValidator', () {
    test('empty or whitespace body is rejected', () {
      expect(JournalValidator.body(''), isNotNull);
      expect(JournalValidator.body('   \n '), isNotNull);
    });
    test('body length boundary', () {
      expect(JournalValidator.body('a' * kMaxBodyLength), isNull);
      expect(JournalValidator.body('a' * (kMaxBodyLength + 1)), isNotNull);
    });
    test('title length boundary', () {
      expect(JournalValidator.title('a' * kMaxTitleLength), isNull);
      expect(JournalValidator.title('a' * (kMaxTitleLength + 1)), isNotNull);
    });
  });

  group('JournalEntry', () {
    final entry = JournalEntry(
      id: 'e1',
      title: '',
      body: 'Long day of studying for finals\nsecond line',
      tags: const ['exams', 'sleep'],
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

    test('displayTitle falls back to first body line', () {
      expect(entry.displayTitle, 'Long day of studying for finals');
    });
    test('search matches tags, title and body, case-insensitive', () {
      expect(entry.matches('EXAMS'), isTrue);
      expect(entry.matches('finals'), isTrue);
      expect(entry.matches(''), isTrue);
      expect(entry.matches('vacation'), isFalse);
    });
    test('fields owned by Zen Lens survive a round trip', () {
      final map = entry.toMap()..addAll({'baselineScore': -0.4, 'riskFlag': false});
      final back = JournalEntry.fromMap('e1', map);
      expect(back.extra['baselineScore'], -0.4);
      expect(back.extra['riskFlag'], false);
      expect(back.toMap().containsKey('baselineScore'), isFalse);
    });
    test('copyWith clearPhoto removes the photo path', () {
      final withPhoto = entry.copyWith(photoPath: 'users/u/photos/e1.jpg');
      expect(withPhoto.photoPath, isNotNull);
      expect(withPhoto.copyWith(clearPhoto: true).photoPath, isNull);
    });
    test('Timestamp conversion', () {
      final back = JournalEntry.fromMap('e1', {
        'body': 'x',
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, 2)),
      });
      expect(back.createdAt, DateTime(2026, 1, 2));
    });
  });
}
