import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:charset/charset.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:infrastructure_url_metadata/core.dart';
import 'package:infrastructure_url_metadata/src/metadata_parse_web.dart' as web;
import 'package:infrastructure_url_metadata/src/url_guard.dart';
import 'package:packages_domain/item.dart';

final Uri _url = Uri.parse('https://example.com/item');
const Map<String, String> _html = {'content-type': 'text/html; charset=utf-8'};

http.StreamedResponse _response(
  Object body, {
  int status = 200,
  Map<String, String> headers = _html,
}) => http.StreamedResponse(
  switch (body) {
    final Stream<List<int>> stream => stream,
    final List<int> bytes => Stream.value(bytes),
    final String text => Stream.value(utf8.encode(text)),
    _ => throw ArgumentError(),
  },
  status,
  headers: headers,
);

HttpUrlMetadataService _service(
  FutureOr<http.StreamedResponse> Function(http.BaseRequest request) handler,
) => HttpUrlMetadataService(
  client: MockClient.streaming((request, _) async => handler(request)),
);

Future<UrlMetadata> _metadata(
  Object body, {
  Map<String, String> headers = _html,
}) async {
  final result = await _service(
    (_) => _response(body, headers: headers),
  ).fetch(_url);
  return (result as UrlMetadataSuccess).metadata;
}

Future<UrlMetadataFailure> _failure(HttpUrlMetadataService service) async =>
    ((await service.fetch(_url)) as UrlMetadataError).failure;

void main() {
  group('parse', () {
    const og = '<meta property="og:title" content="OG">';
    const twitter = '<meta name="twitter:title" content="Twitter">';
    const title = '<title> Page\n  title </title>';
    for (final (name, head, expected) in [
      ('og first', '$title$twitter$og', 'OG'),
      ('twitter next', '$title$twitter', 'Twitter'),
      ('title last', title, 'Page title'),
      ('empty is skipped', '<meta property="og:title" content=" ">$title',
          'Page title'),
      ('none', '', null),
    ]) {
      test('title: $name', () async {
        expect((await _metadata('<head>$head</head>')).title, expected);
      });
    }

    String meta(String key, String value) =>
        '<meta property="$key" content="$value">';
    const ld =
        '<script type="application/ld+json">'
        '{"@type":"Product","image":["/ld.png"]}</script>';
    for (final (name, head, expected) in [
      (
        'secure_url first',
        meta('og:image', '/a.png') + meta('og:image:secure_url', '/s.png'),
        'https://example.com/s.png',
      ),
      (
        'og before twitter',
        meta('twitter:image', '/t.png') + meta('og:image', '/a.png'),
        'https://example.com/a.png',
      ),
      ('twitter before JSON-LD', '$ld${meta('twitter:image', '/t.png')}',
          'https://example.com/t.png'),
      ('JSON-LD', ld, 'https://example.com/ld.png'),
      ('relative', meta('og:image', 'img/a.png'),
          'https://example.com/img/a.png'),
      ('protocol relative', meta('og:image', '//cdn.example.com/a.png'),
          'https://cdn.example.com/a.png'),
      ('data is dropped', meta('og:image', 'data:image/png;base64,AA'), null),
      ('private is dropped', meta('og:image', 'http://192.168.0.1/a.png'),
          null),
      ('too long', meta('og:image', '/${'a' * 2100}'), null),
      (
        'logo and body images are not used',
        '<script type="application/ld+json">{"logo":"/logo.png"}</script>'
            '</head><body><img src="/body.png">',
        null,
      ),
    ]) {
      test('image: $name', () async {
        expect((await _metadata('<head>$head</head>')).imageUrl, expected);
      });
    }

    test('does not produce "null" from JSON-LD without values', () async {
      final metadata = await _metadata(
        '<script type="application/ld+json">{"name":null,"image":null}'
        '</script><script type="application/ld+json">[1,null,{"image":[2]}]'
        '</script><script type="application/ld+json">{broken</script>',
      );

      expect(metadata, const UrlMetadata());
    });

    test('accepts broken HTML', () async {
      final metadata = await _metadata('<<title>A</titl<meta <div');

      expect(metadata.imageUrl, isNull);
    });

    test('keeps canonical URL', () async {
      final metadata = await _metadata('<link rel="canonical" href="/c">');

      expect(metadata.canonicalUrl, 'https://example.com/c');
    });
  });

  group('charset', () {
    const source = '<title>ほしい物の名前</title>';
    for (final (name, encoded) in [
      ('Shift_JIS', const ShiftJISEncoder().convert(source)),
      ('EUC-JP', eucJp.encode(source)),
    ]) {
      test('$name by header', () async {
        final metadata = await _metadata(
          encoded,
          headers: {'content-type': 'text/html; charset=$name'},
        );
        expect(metadata.title, 'ほしい物の名前');
      });

      test('$name by meta', () async {
        final metadata = await _metadata(
          [...ascii.encode('<meta charset="$name">'), ...encoded],
          headers: {'content-type': 'text/html'},
        );
        expect(metadata.title, 'ほしい物の名前');
      });
    }

    test('UTF-8 by BOM wins over the header', () async {
      final metadata = await _metadata(
        [0xef, 0xbb, 0xbf, ...utf8.encode(source)],
        headers: {'content-type': 'text/html; charset=shift_jis'},
      );
      expect(metadata.title, 'ほしい物の名前');
    });

    test('UTF-8 by default', () async {
      final metadata = await _metadata(
        source,
        headers: {'content-type': 'text/html'},
      );
      expect(metadata.title, 'ほしい物の名前');
    });

    test('drops the title of an unknown charset', () async {
      final metadata = await _metadata(
        utf8.encode('$source<meta property="og:image" content="/a.png">'),
        headers: {'content-type': 'text/html; charset=big5'},
      );
      expect(metadata.title, isNull);
      expect(metadata.imageUrl, 'https://example.com/a.png');
    });

    test('drops a title that cannot be decoded', () async {
      final metadata = await _metadata([
        ...ascii.encode('<title>'),
        0xff,
        0xfe,
        ...ascii.encode('</title>'),
      ]);
      expect(metadata.title, isNull);
    });
  });

  group('response', () {
    test('sends only the accept header', () async {
      http.BaseRequest? sent;
      await _service((request) {
        sent = request;
        return _response('');
      }).fetch(_url);

      expect(sent!.method, 'GET');
      expect(sent!.followRedirects, isFalse);
      expect(sent!.headers.keys, ['Accept']);
    });

    test('stops reading an endless body at 1 MiB', () async {
      var cancelled = false;
      var sent = 0;
      Stream<List<int>> endless() async* {
        try {
          yield utf8.encode('<title>Head</title>');
          while (true) {
            sent += 64 * 1024;
            yield List.filled(64 * 1024, 0x20);
          }
        } finally {
          cancelled = true;
        }
      }

      final metadata = await _metadata(endless());

      expect(metadata.title, 'Head');
      expect(sent, lessThanOrEqualTo(urlMetadataMaxBytes + 64 * 1024));
      expect(cancelled, isTrue);
    });

    test('ignores what follows the limit', () async {
      final metadata = await _metadata(
        '${' ' * urlMetadataMaxBytes}<title>Late</title>',
      );
      expect(metadata.title, isNull);
    });

    test('uses a direct image link without reading it', () async {
      var listened = false;
      final body = StreamController<List<int>>(
        onListen: () => listened = true,
      );
      addTearDown(body.close);
      final result = await _service(
        (_) => _response(body.stream, headers: {'content-type': 'image/png'}),
      ).fetch(_url);

      expect(
        (result as UrlMetadataSuccess).metadata,
        UrlMetadata(imageUrl: _url.toString()),
      );
      expect(listened, isTrue);
      expect(body.hasListener, isFalse);
    });

    for (final (status, type, expected) in [
      (204, 'text/html', UrlMetadataFailure.failed),
      (404, 'text/html', UrlMetadataFailure.failed),
      (200, 'application/pdf', UrlMetadataFailure.unsupported),
    ]) {
      test('$status $type', () async {
        final service = _service(
          (_) => _response(
            '<title>x</title>',
            status: status,
            headers: {'content-type': type},
          ),
        );
        expect(await _failure(service), expected);
      });
    }

    test('reports a connection failure as offline', () async {
      final service = _service((_) => throw const SocketException('down'));
      expect(await _failure(service), UrlMetadataFailure.offline);
    });

    test('turns errors into a failure without the URL', () async {
      final service = _service((_) => throw StateError('$_url'));
      final result = await service.fetch(_url);

      expect('$result', 'UrlMetadataError(failed)');
    });
  });

  group('redirect', () {
    HttpUrlMetadataService chain(int count, List<Uri> visited) =>
        _service((request) {
          visited.add(request.url);
          return visited.length > count
              ? _response('<meta property="og:image" content="a.png">')
              : _response(
                  '',
                  status: 302,
                  headers: {'location': '/r${visited.length}/'},
                );
        });

    test('follows 5 times and resolves against the last URL', () async {
      final visited = <Uri>[];
      final result = await chain(5, visited).fetch(_url);

      expect(visited, hasLength(6));
      expect(
        (result as UrlMetadataSuccess).metadata.imageUrl,
        'https://example.com/r5/a.png',
      );
    });

    test('gives up at the 6th redirect', () async {
      final visited = <Uri>[];
      expect(await _failure(chain(6, visited)), UrlMetadataFailure.failed);
      expect(visited, hasLength(6));
    });

    for (final location in [
      'file:///etc/hosts',
      'http://10.0.0.1/',
      'http://localhost/',
      'https://user@example.com/',
      'http://[::1]/',
    ]) {
      test('does not follow to $location', () async {
        var count = 0;
        final service = _service((_) {
          count++;
          return _response('', status: 301, headers: {'location': location});
        });

        expect(await _failure(service), UrlMetadataFailure.failed);
        expect(count, 1);
      });
    }
  });

  test('allows only public hosts', () {
    for (final url in [
      'https://example.com/',
      'http://8.8.8.8/',
      'http://[2001:db8::1]/',
    ]) {
      expect(isFetchableUrl(Uri.parse(url)), isTrue, reason: url);
    }
    for (final url in [
      'ftp://example.com/',
      'https://user:password@example.com/',
      'http://localhost./',
      'http://printer.local/',
      'http://127.0.0.1/',
      'http://127.1/',
      'http://2130706433/',
      'http://0x7f.0.0.1/',
      'http://0.0.0.0/',
      'http://10.1.2.3/',
      'http://172.16.0.1/',
      'http://192.168.1.1/',
      'http://169.254.169.254/',
      'http://100.64.0.1/',
      'http://224.0.0.1/',
      'http://[::]/',
      'http://[::1]/',
      'http://[fe80::1]/',
      'http://[fd00::1]/',
      'http://[::ffff:127.0.0.1]/',
      'http://[64:ff9b::a00:1]/',
      'http://router/',
      'http://nas.lan/',
      'http://db.internal/',
      'http://192.0.0.8/',
      'http://198.19.0.1/',
      'http://[2002:c0a8:101::1]/',
    ]) {
      expect(isFetchableUrl(Uri.parse(url)), isFalse, reason: url);
    }
  });

  group('heavy HTML', () {
    // 閉じない入れ子は、解析時間が大きさの2乗で増える
    final nested = '<title>a</title>${'<div>' * 100000}';

    test('gives up while parsing without blocking', () async {
      var ticks = 0;
      final ticker = Timer.periodic(
        const Duration(milliseconds: 50),
        (_) => ticks++,
      );
      addTearDown(ticker.cancel);
      final service = HttpUrlMetadataService(
        client: MockClient.streaming((_, _) async => _response(nested)),
        timeout: const Duration(seconds: 1),
      );
      final stopwatch = Stopwatch()..start();

      expect(await _failure(service), UrlMetadataFailure.timeout);

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(ticks, greaterThan(5));
    });

    test('reads only the head of the text on the web', () async {
      final metadata = await web.parseUrlMetadataUntil(
        Completer<void>().future,
        '<title>a</title>${' ' * web.webMetadataMaxLength}'
        '<meta property="og:title" content="b">',
        baseUrl: _url,
        reliableText: true,
      );

      expect(metadata.title, 'a');
    });
  });

  group('time limit', () {
    for (final (name, handler) in [
      ('no response', (http.BaseRequest _) =>
          Completer<http.StreamedResponse>().future),
      ('stalled body', (http.BaseRequest _) =>
          Future.syncValue(_response(StreamController<List<int>>().stream))),
    ]) {
      test(name, () {
        fakeAsync((async) {
          UrlMetadataResult? result;
          unawaited(
            _service(handler).fetch(_url).then((value) => result = value),
          );

          async.elapse(const Duration(milliseconds: 9999));
          expect(result, isNull);
          async.elapse(const Duration(milliseconds: 1));
          expect('$result', 'UrlMetadataError(timeout)');
        });
      });
    }

    test('aborts the request on demand', () async {
      final abort = Completer<void>();
      Future<void>? trigger;
      final service = _service((request) {
        trigger = (request as http.Abortable).abortTrigger;
        return Completer<http.StreamedResponse>().future;
      });
      final result = service.fetch(_url, abortTrigger: abort.future);
      await Future<void>.delayed(Duration.zero);
      abort.complete();

      expect('${await result}', 'UrlMetadataError(failed)');
      await trigger;
    });
  });
}
