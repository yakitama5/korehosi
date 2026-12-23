import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_share/core.dart';
import 'package:packages_domain/share.dart';

/// 1x1のPNG
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

/// 20000x20000と宣言するPNG
final Uint8List _hugePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAATiAAAE4gCAYAAADjcEY5AAAAC0lEQVR4nGNggAEA'
  'AAoAAX+AdF4AAAAASUVORK5CYII=',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory support;
  late Directory pending;
  setUp(() {
    support = Directory.systemTemp.createTempSync('support');
    pending = Directory.systemTemp.createTempSync('pending');
    addTearDown(() {
      support.deleteSync(recursive: true);
      pending.deleteSync(recursive: true);
    });
  });

  FileSharedImageStore open({
    Future<Uint8List> Function(Uint8List, String)? encode,
  }) => FileSharedImageStore(
    supportDirectory: () async => support,
    encode: encode ?? (bytes, _) async => bytes,
  );

  String source(List<int> bytes) =>
      (File('${pending.path}/source')..writeAsBytesSync(bytes)).path;

  Directory folder(String id) =>
      Directory('${support.path}/incoming_shares/$id');

  final id = IncomingShareId('a');

  Future<Object?> importFailure(List<int> bytes) async {
    final result = await open().import(id, source(bytes));
    expect(folder('a').existsSync(), isFalse);
    return (result as SharedImageRejected).failure;
  }

  test('copies a valid image and finds it', () async {
    final store = open();

    final result = await store.import(id, source(_png));

    final image = (result as SharedImageImported).image;
    expect(
      image,
      const SharedImage(fileName: 'image.png', mimeType: 'image/png'),
    );
    expect(File(store.pathOf(id, image)!).readAsBytesSync(), _png);
  });

  test('rejects 10 MiB and accepts one byte less', () async {
    Uint8List padded(int length) => Uint8List(length)..setAll(0, _png);

    expect(
      await importFailure(padded(maxSharedImageBytes)),
      SharedImageFailure.tooLarge,
    );
    expect(
      await open().import(id, source(padded(maxSharedImageBytes - 1))),
      isA<SharedImageImported>(),
    );
  });

  test('judges the type from the content', () async {
    expect(
      await importFailure(utf8.encode('<svg xmlns="http://www.w3.org/"/>')),
      SharedImageFailure.unsupported,
    );
    expect(
      await importFailure([..._png.take(8), 1, 2, 3]),
      SharedImageFailure.unreadable,
    );
    expect(
      await open().import(id, '${pending.path}/none'),
      isA<SharedImageRejected>(),
    );
  });

  test('does not use an ID that is not a name', () async {
    final result = await open().import(IncomingShareId('../a'), source(_png));

    expect(result, isA<SharedImageRejected>());
    expect(Directory('${support.path}/a').existsSync(), isFalse);
  });

  test('converts HEIC to JPEG or reports it as unsupported', () async {
    final heic = [0, 0, 0, 24, ...ascii.encode('ftypheic'), 0, 0, 0, 0];

    final failed = await open(
      encode: (_, _) async => throw UnsupportedError('no codec'),
    ).import(id, source(heic));
    // 変換後の内容も確認する
    final converted = await open(
      encode: (_, _) async => _png,
    ).import(id, source(heic));

    expect(
      (failed as SharedImageRejected).failure,
      SharedImageFailure.unsupported,
    );
    expect((converted as SharedImageImported).image.mimeType, 'image/png');
  });

  test('stores the re-encoded image instead of the shared one', () async {
    final requested = <String>[];
    final original = Uint8List.fromList([..._png, 1, 2, 3]);
    final store = open(
      encode: (_, mimeType) async {
        requested.add(mimeType);
        return _png;
      },
    );

    final result = await store.import(id, source(original));

    final image = (result as SharedImageImported).image;
    expect(requested, ['image/png']);
    expect(File(store.pathOf(id, image)!).readAsBytesSync(), _png);
  });

  test('does not keep the original when re-encoding fails', () async {
    final result = await open(
      encode: (_, _) async => throw StateError('encode'),
    ).import(id, source(_png));

    expect(
      (result as SharedImageRejected).failure,
      SharedImageFailure.unsupported,
    );
    expect(folder('a').existsSync(), isFalse);
  });

  test('rejects too many pixels before decoding', () async {
    expect(await importFailure(_hugePng), SharedImageFailure.tooLarge);
  });

  test('does not retry an image whose import never finished', () async {
    final started = Completer<void>();
    final never = Completer<Uint8List>();
    // プロセスが落ちた場合と同じく、終わらない取り込みを残す
    final first = open(
      encode: (_, _) {
        started.complete();
        return never.future;
      },
    ).import(id, source(_png));
    await started.future;

    var retried = false;
    final next = open(
      encode: (bytes, _) async {
        retried = true;
        return bytes;
      },
    );
    await next.retain({});
    final result = await next.import(id, source(_png));

    expect(
      (result as SharedImageRejected).failure,
      SharedImageFailure.unreadable,
    );
    expect(retried, isFalse);
    never.complete(_png);
    await first;
  });

  test('tries again after a finished failure', () async {
    await open(
      encode: (_, _) async => throw StateError('encode'),
    ).import(id, source(_png));

    expect(
      await open().import(id, source(_png)),
      isA<SharedImageImported>(),
    );
  });

  test('keeps only the given receipts', () async {
    final store = open();
    await store.import(id, source(_png));
    await store.import(IncomingShareId('b'), source(_png));

    await store.retain({id});

    expect(folder('a').existsSync(), isTrue);
    expect(folder('b').existsSync(), isFalse);
    await store.retain({});
    expect(folder('a').existsSync(), isFalse);
  });
}
