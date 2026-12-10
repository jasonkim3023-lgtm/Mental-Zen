import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

const int kMaxPhotoBytes = 5 * 1024 * 1024; // 5 MB, matches Storage rules
const Set<String> kAllowedPhotoTypes = {'jpg', 'jpeg', 'png', 'heic', 'webp'};

/// Checks a picked photo before upload. Returns an error message or null.
String? validatePhoto({required String fileName, required int sizeBytes}) {
  final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
  if (!kAllowedPhotoTypes.contains(ext)) return 'Only JPG, PNG, HEIC or WebP images are allowed.';
  if (sizeBytes <= 0) return 'That image is empty.';
  if (sizeBytes > kMaxPhotoBytes) return 'Photos must be 5 MB or smaller.';
  return null;
}

String contentTypeFor(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  return switch (ext) {
    'png' => 'image/png',
    'heic' => 'image/heic',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

/// Uploads and deletes journal photos at users/{uid}/photos/{entryId}.{ext}.
class PhotoService {
  PhotoService(this._storage, this.uid);

  final FirebaseStorage _storage;
  final String uid;

  String pathFor(String entryId, String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return 'users/$uid/photos/$entryId.$ext';
  }

  /// Uploads the photo and returns its storage path (saved on the entry).
  /// Throws [ArgumentError] if the photo is invalid.
  Future<String> upload({
    required String entryId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final error = validatePhoto(fileName: fileName, sizeBytes: bytes.length);
    if (error != null) throw ArgumentError(error);
    final path = pathFor(entryId, fileName);
    await _storage
        .ref(path)
        .putData(bytes, SettableMetadata(contentType: contentTypeFor(fileName)));
    return path;
  }

  Future<String> downloadUrl(String path) => _storage.ref(path).getDownloadURL();

  /// Deletes a photo; a photo that is already gone is not an error.
  Future<void> delete(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
