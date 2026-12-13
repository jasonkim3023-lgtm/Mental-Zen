import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/journal_entry.dart';
import '../features/insights/sentiment.dart';

/// A journal entry plus whether it is still waiting to sync to the server.
class SyncedEntry {
  const SyncedEntry(this.entry, {required this.pendingSync});
  final JournalEntry entry;
  final bool pendingSync;
}

/// Reads and writes journal entries at users/{uid}/entries/{id}.
class JournalRepository {
  JournalRepository(this._db, this.uid);

  final FirebaseFirestore _db;
  final String uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(uid).collection('entries');

  /// Creates an id on the device (works offline). Because the id is chosen
  /// before saving, a queued offline write can never create a duplicate.
  String newId() => _col.doc().id;

  /// Creates or updates an entry. Recomputes the offline sentiment and risk
  /// fields and clears the cloud score to prevent stale analysis.
  ///
  /// Do not await this before navigating away: offline it only completes on
  /// reconnection. The local cache (and the list) updates immediately.
  Future<void> save(JournalEntry entry) {
    final error =
        JournalValidator.body(entry.body) ??
        JournalValidator.title(entry.title);
    if (error != null) throw ArgumentError(error);
    return _col.doc(entry.id).set({
      ...entry.toMap(),
      'baselineScore': baselineScore(entry.body),
      'riskFlag': riskFlag('${entry.title} ${entry.body}'),
      'aiScore': null,
    }, SetOptions(merge: true));
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<JournalEntry?> get(String id) async {
    final snap = await _col.doc(id).get();
    return snap.exists ? JournalEntry.fromMap(snap.id, snap.data()!) : null;
  }

  /// Newest first, including local unsynced changes.
  Stream<List<SyncedEntry>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .snapshots(includeMetadataChanges: true)
      .map(
        (q) => q.docs
            .map(
              (d) => SyncedEntry(
                JournalEntry.fromMap(d.id, d.data()),
                pendingSync: d.metadata.hasPendingWrites,
              ),
            )
            .toList(),
      );

  Future<List<Map<String, dynamic>>> exportAll() async {
    final q = await _col.orderBy('createdAt').get();
    return q.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }
}
