import 'package:packages_domain/share.dart';
import 'package:test/test.dart';

void main() {
  void accepted(String text, String url) {
    final result = extractSharedUrl(text);
    expect(result, isA<SharedUrlAccepted>(), reason: text);
    expect((result as SharedUrlAccepted).url.toString(), url);
  }

  void notFound(String text) =>
      expect(extractSharedUrl(text), isA<SharedUrlNotFound>(), reason: text);

  void invalid(String text) =>
      expect(extractSharedUrl(text), isA<SharedUrlInvalid>(), reason: text);

  test('takes the first valid URL from the text', () {
    accepted(
      '商品 https://example.com/a?b=1#c と https://example.com/d',
      'https://example.com/a?b=1#c',
    );
    accepted('HTTP://Example.com/A', 'http://example.com/A');
    accepted('前\u3000https://example.com/a\u3000後', 'https://example.com/a');
    accepted('<https://example.com/a>', 'https://example.com/a');
    accepted('"https://example.com/a"', 'https://example.com/a');
    accepted('a\nhttps://example.com/a\nb', 'https://example.com/a');
    // 無効な候補は飛ばす
    accepted(
      'https://user@example.com https://example.com/ok',
      'https://example.com/ok',
    );
  });

  test('drops trailing punctuation and unmatched closing brackets', () {
    const url = 'https://example.com/a';
    for (final suffix in [
      '。',
      '、',
      '．',
      '，',
      '.',
      ',',
      '!',
      '?',
      '！',
      '？',
      ';',
      ':',
      ')',
      '）',
      '」',
      '』',
      ']',
      '】',
      '>',
      ').',
      '）。',
      '」！！',
    ]) {
      accepted('$url$suffix', url);
    }
    accepted('(詳しくは $url)', url);
  });

  test('keeps balanced brackets and punctuation inside the URL', () {
    accepted(
      'https://en.wikipedia.org/wiki/Foo_(bar)',
      'https://en.wikipedia.org/wiki/Foo_(bar)',
    );
    accepted(
      '(https://en.wikipedia.org/wiki/Foo_(bar))。',
      'https://en.wikipedia.org/wiki/Foo_(bar)',
    );
    accepted('https://example.com/a.b,c?d=e', 'https://example.com/a.b,c?d=e');
  });

  test('reports a text without a URL', () {
    notFound('');
    notFound('欲しい物');
    notFound('ftp://example.com javascript:alert(1) intent://open');
  });

  test('reports a text with only invalid URLs', () {
    invalid('https://');
    invalid('http:///path');
    invalid('https://user:password@example.com/');
    invalid('https://example.com/${'a' * 2029}');
  });

  test('accepts a URL of up to 2048 characters', () {
    final url = 'https://example.com/${'a' * 2028}';
    expect(url.length, sharedUrlMaxLength);
    accepted(url, url);
  });

  test('scans only the first 8192 characters', () {
    const url = 'https://example.com/a';
    final padding = ' ' * (sharedTextScanLength - url.length);
    accepted('$padding$url', url);
    accepted('$padding$url more', url);
    // 切れ目をまたぐ候補は数えない
    notFound('$padding${url}bc');
    notFound('$padding $url');
  });

  test('does not include the URL in toString', () {
    final result = extractSharedUrl('https://example.com/secret');
    final share = IncomingShare(
      id: IncomingShareId('id'),
      receivedAt: DateTime(2026),
      source: IncomingShareSource.androidSend,
      url: (result as SharedUrlAccepted).url,
    );
    final raw = RawIncomingShare(
      v: 1,
      kind: 'text',
      id: IncomingShareId('id'),
      receivedAt: DateTime(2026),
      source: IncomingShareSource.androidSend,
      text: 'https://example.com/secret',
    );

    for (final value in [
      result,
      share,
      raw,
      IncomingShareState(pending: share, draft: share),
    ]) {
      expect(value.toString(), isNot(contains('example')));
    }
  });
}
