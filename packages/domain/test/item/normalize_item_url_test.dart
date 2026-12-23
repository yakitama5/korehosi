import 'package:packages_domain/item.dart';
import 'package:test/test.dart';

void main() {
  const base = 'https://example.com/a';

  test('treats equivalent URLs as the same', () {
    for (final url in [
      ' $base ',
      'HTTPS://Example.COM/a',
      'https://example.com:443/a',
      '$base#reviews',
      '$base/',
    ]) {
      expect(normalizeItemUrl(url), base, reason: url);
    }
    expect(
      normalizeItemUrl('http://example.com:80/'),
      'http://example.com',
    );
  });

  test('keeps different URLs apart', () {
    for (final (left, right) in [
      ('http://example.com/a', base),
      ('https://www.example.com/a', base),
      ('https://example.com:8443/a', base),
      ('$base?a=1&b=2', '$base?b=2&a=1'),
      ('$base?utm_source=x', base),
      ('https://example.com/A', base),
    ]) {
      expect(
        normalizeItemUrl(left),
        isNot(normalizeItemUrl(right)),
        reason: left,
      );
    }
  });

  test('keeps other values', () {
    expect(normalizeItemUrl(' memo/ '), 'memo/');
  });
}
