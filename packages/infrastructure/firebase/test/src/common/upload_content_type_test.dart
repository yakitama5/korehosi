import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/service/firebase_storage_service.dart';

void main() {
  test('uses the type of the uploaded bytes', () {
    expect(uploadContentType([0xff, 0xd8, 0xff, 0xe0]), 'image/jpeg');
    expect(uploadContentType('GIF89a'.codeUnits), 'image/gif');
    expect(uploadContentType('RIFF0000WEBP'.codeUnits), 'image/webp');
    expect(uploadContentType([1, 2, 3]), 'image/png');
  });
}
