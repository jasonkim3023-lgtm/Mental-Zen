import 'package:flutter_test/flutter_test.dart';

import 'package:mental_zen/features/journal/photo_service.dart';

void main() {
  group('validatePhoto', () {
    test('accepts a normal jpg', () {
      expect(validatePhoto(fileName: 'IMG_1.JPG', sizeBytes: 200000), isNull);
    });
    test('rejects non-image types', () {
      expect(validatePhoto(fileName: 'notes.pdf', sizeBytes: 1000), isNotNull);
      expect(validatePhoto(fileName: 'noextension', sizeBytes: 1000), isNotNull);
    });
    test('size boundary: exactly 5 MB ok, one byte over rejected', () {
      expect(validatePhoto(fileName: 'a.png', sizeBytes: kMaxPhotoBytes), isNull);
      expect(validatePhoto(fileName: 'a.png', sizeBytes: kMaxPhotoBytes + 1), isNotNull);
    });
    test('rejects empty files', () {
      expect(validatePhoto(fileName: 'a.png', sizeBytes: 0), isNotNull);
    });
  });

  test('content types', () {
    expect(contentTypeFor('a.png'), 'image/png');
    expect(contentTypeFor('a.jpeg'), 'image/jpeg');
    expect(contentTypeFor('a.webp'), 'image/webp');
  });
}
