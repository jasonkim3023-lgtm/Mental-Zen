import 'package:cloud_firestore/cloud_firestore.dart';

const int kMaxTitleLength = 100;
const int kMaxBodyLength = 10000;

/// A journal entry, stored at users/{uid}/entries/{id}.
///
/// `baselineScore`, `aiScore` and `riskFlag` are written by the Zen Lens
/// code (Zachari); this model only carries them through untouched.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
    this.photoPath,
    this.extra = const {},
  });

  final String id;
  final String title;
  final String body;
  final List<String> tags;
  final String? photoPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Fields owned by other features (scores, risk flag), preserved on save.
  final Map<String, dynamic> extra;

  static const _ownFields = {'title', 'body', 'tags', 'photoPath', 'createdAt', 'updatedAt'};

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'tags': tags,
        'photoPath': photoPath,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory JournalEntry.fromMap(String id, Map<String, dynamic> map) {
    DateTime ts(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();
    return JournalEntry(
      id: id,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      tags: List<String>.from(map['tags'] as List? ?? const []),
      photoPath: map['photoPath'] as String?,
      createdAt: ts(map['createdAt']),
      updatedAt: ts(map['updatedAt']),
      extra: Map.fromEntries(map.entries.where((e) => !_ownFields.contains(e.key))),
    );
  }

  JournalEntry copyWith({
    String? title,
    String? body,
    List<String>? tags,
    String? photoPath,
    bool clearPhoto = false,
    DateTime? updatedAt,
  }) =>
      JournalEntry(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        tags: tags ?? this.tags,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        extra: extra,
      );

  /// Title to show in lists: the title, or the first line of the body.
  String get displayTitle {
    if (title.trim().isNotEmpty) return title.trim();
    final firstLine = body.trim().split('\n').first;
    return firstLine.length > 40 ? '${firstLine.substring(0, 40)}…' : firstLine;
  }

  /// Case-insensitive match on tag, title or body (used by search).
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        body.toLowerCase().contains(q) ||
        tags.any((t) => t.toLowerCase().contains(q));
  }
}

class JournalValidator {
  JournalValidator._();

  static String? title(String title) =>
      title.length > kMaxTitleLength ? 'Title must be $kMaxTitleLength characters or fewer.' : null;

  static String? body(String body) {
    if (body.trim().isEmpty) return 'Write something before saving.';
    if (body.length > kMaxBodyLength) return 'Entry must be $kMaxBodyLength characters or fewer.';
    return null;
  }
}
