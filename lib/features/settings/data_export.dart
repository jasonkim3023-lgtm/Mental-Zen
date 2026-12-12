import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Builds the "export my data" JSON. Pure function so it can be tested.
/// Timestamps become ISO-8601 strings; the FCM token is left out.
String buildExportJson({
  required String uid,
  required Map<String, dynamic> profile,
  required List<Map<String, dynamic>> checkins,
  required List<Map<String, dynamic>> entries,
  DateTime? exportedAt,
}) {
  Object? clean(Object? v) {
    if (v is Timestamp) return v.toDate().toIso8601String();
    if (v is DateTime) return v.toIso8601String();
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), clean(val)));
    if (v is List) return v.map(clean).toList();
    return v;
  }

  final safeProfile = Map<String, dynamic>.from(profile)
    ..remove('fcmToken')
    ..remove('fcmUpdatedAt');

  return const JsonEncoder.withIndent('  ').convert({
    'app': 'Mental Zen',
    'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
    'userId': uid,
    'profile': clean(safeProfile),
    'checkins': clean(checkins),
    'journalEntries': clean(entries),
  });
}
