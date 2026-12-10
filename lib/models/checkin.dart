import 'package:cloud_firestore/cloud_firestore.dart';

/// Default tags offered on the check-in screen.
const List<String> kDefaultTags = [
  'sleep',
  'exams',
  'work',
  'social',
  'exercise',
  'family',
  'food',
  'outdoors',
  'screen time',
  'self-care',
];

const int kMaxTags = 10;
const int kMaxNoteLength = 500;

/// Formats a date as the yyyy-MM-dd key used as the check-in document id.
/// Using the day as the id makes "one check-in per day" automatic and means
/// an offline save that syncs later can never create a duplicate.
String dayKeyFor(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// One daily mood check-in, stored at users/{uid}/checkins/{dayKey}.
class Checkin {
  const Checkin({
    required this.dayKey,
    required this.mood,
    required this.tags,
    required this.note,
    required this.createdAt,
  });

  final String dayKey;
  final int mood; // 1–5
  final List<String> tags;
  final String note;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'dayKey': dayKey,
        'mood': mood,
        'tags': tags,
        'note': note,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory Checkin.fromMap(Map<String, dynamic> map) {
    final created = map['createdAt'];
    return Checkin(
      dayKey: map['dayKey'] as String? ?? '',
      mood: (map['mood'] as num?)?.toInt() ?? 3,
      tags: List<String>.from(map['tags'] as List? ?? const []),
      note: map['note'] as String? ?? '',
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }

  Checkin copyWith({int? mood, List<String>? tags, String? note}) => Checkin(
        dayKey: dayKey,
        mood: mood ?? this.mood,
        tags: tags ?? this.tags,
        note: note ?? this.note,
        createdAt: createdAt,
      );
}

/// Validation for check-in input. Returns an error message, or null if valid.
class CheckinValidator {
  CheckinValidator._();

  static String? mood(int? mood) {
    if (mood == null) return 'Pick how you feel today.';
    if (mood < 1 || mood > 5) return 'Mood must be between 1 and 5.';
    return null;
  }

  static String? tags(List<String> tags) {
    if (tags.length > kMaxTags) return 'Choose up to $kMaxTags tags.';
    if (tags.any((t) => t.trim().isEmpty)) return 'Tags cannot be empty.';
    return null;
  }

  static String? note(String note) {
    if (note.length > kMaxNoteLength) {
      return 'Note must be $kMaxNoteLength characters or fewer.';
    }
    return null;
  }

  static String? validate({int? mood, required List<String> tags, required String note}) =>
      CheckinValidator.mood(mood) ?? CheckinValidator.tags(tags) ?? CheckinValidator.note(note);
}
