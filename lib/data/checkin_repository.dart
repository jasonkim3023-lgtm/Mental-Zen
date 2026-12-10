import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/checkin.dart';

/// Reads and writes mood check-ins at users/{uid}/checkins/{dayKey}.
class CheckinRepository {
  CheckinRepository(this._db, this.uid);

  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(uid).collection('checkins');

  /// Saves (creates or replaces) the check-in for its day.
  ///
  /// The returned future completes when the server confirms the write. When
  /// offline it does not complete until reconnection, so the UI should NOT
  /// await it before closing the screen: the local cache updates immediately.
  Future<void> save(Checkin checkin) {
    final error =
        CheckinValidator.validate(mood: checkin.mood, tags: checkin.tags, note: checkin.note);
    if (error != null) throw ArgumentError(error);
    return _col.doc(checkin.dayKey).set(checkin.toMap());
  }

  Stream<Checkin?> watchDay(String dayKey) => _col
      .doc(dayKey)
      .snapshots()
      .map((s) => s.exists ? Checkin.fromMap(s.data()!) : null);

  /// Most recent check-ins first.
  Stream<List<Checkin>> watchRecent({int limit = 30}) => _col
      .orderBy('dayKey', descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => q.docs.map((d) => Checkin.fromMap(d.data())).toList());

  Future<List<Map<String, dynamic>>> exportAll() async {
    final q = await _col.orderBy('dayKey').get();
    return q.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }
}
