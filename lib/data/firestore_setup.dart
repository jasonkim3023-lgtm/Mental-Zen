import 'package:cloud_firestore/cloud_firestore.dart';

/// Turns on Firestore offline persistence. Call once in main() right after
/// `Firebase.initializeApp(...)` and before any Firestore read or write.
///
/// With persistence on, reads come from the local cache when offline and
/// writes are queued, then sent automatically when the device reconnects.
void configureFirestoreOffline([FirebaseFirestore? firestore]) {
  (firestore ?? FirebaseFirestore.instance).settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
}
