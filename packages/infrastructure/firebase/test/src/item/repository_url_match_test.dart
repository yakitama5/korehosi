import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';

void main() {
  test('matches saved URLs after normalizing them', () {
    const urls = {'https://example.com/a'};

    expect(
      hasNormalizedUrl([
        'https://example.com/b',
        'HTTPS://EXAMPLE.com/a/#top',
      ], urls),
      isTrue,
    );
    expect(hasNormalizedUrl(['https://example.com/a?x=1'], urls), isFalse);
    expect(hasNormalizedUrl(null, urls), isFalse);
  });
}
