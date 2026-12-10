import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/journal/photo_service.dart';
import '../models/checkin.dart';
import 'checkin_repository.dart';
import 'journal_repository.dart';

/// Overridable in tests (e.g. with FakeFirebaseFirestore).
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final authStateProvider =
    StreamProvider<User?>((ref) => FirebaseAuth.instance.authStateChanges());

/// Signed-in user's id. Screens behind the auth guard can rely on it.
final uidProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull ?? FirebaseAuth.instance.currentUser;
  if (user == null) throw StateError('No signed-in user');
  return user.uid;
});

final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => CheckinRepository(ref.watch(firestoreProvider), ref.watch(uidProvider)),
);

final journalRepositoryProvider = Provider<JournalRepository>(
  (ref) => JournalRepository(ref.watch(firestoreProvider), ref.watch(uidProvider)),
);

final todayCheckinProvider = StreamProvider<Checkin?>(
  (ref) => ref.watch(checkinRepositoryProvider).watchDay(dayKeyFor(DateTime.now())),
);

final recentCheckinsProvider = StreamProvider<List<Checkin>>(
  (ref) => ref.watch(checkinRepositoryProvider).watchRecent(),
);

final journalEntriesProvider = StreamProvider<List<SyncedEntry>>(
  (ref) => ref.watch(journalRepositoryProvider).watchAll(),
);

/// users/{uid} profile document (reminder time, aiOptIn, theme, ...).
final userDocProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final uid = ref.watch(uidProvider);
  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((s) => s.data() ?? <String, dynamic>{});
});

final photoServiceProvider = Provider<PhotoService>(
  (ref) => PhotoService(FirebaseStorage.instance, ref.watch(uidProvider)),
);
