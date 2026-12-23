import 'dart:isolate';

import 'package:packages_domain/item.dart';

import 'metadata_parser.dart';

/// 別のIsolateで解析し、[abort]が完了したら打ち切る
///
/// 深い入れ子のHTMLは解析時間が大きさの2乗で増え、途中で止める手段が
/// Isolateの終了しかない。打ち切りと解析の失敗は例外にする。
Future<UrlMetadata> parseUrlMetadataUntil(
  Future<void> abort,
  String source, {
  required Uri baseUrl,
  required bool reliableText,
}) async {
  final port = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(
      _parse,
      (port.sendPort, source, baseUrl, reliableText),
      onError: port.sendPort,
      onExit: port.sendPort,
    );
    final message = await Future.any<Object?>([
      port.first,
      abort.then((_) => null),
    ]);
    if (message is UrlMetadata) {
      return message;
    }
    throw const FormatException('metadata was not parsed');
  } finally {
    isolate?.kill(priority: Isolate.immediate);
    port.close();
  }
}

void _parse((SendPort, String, Uri, bool) message) {
  final (port, source, baseUrl, reliableText) = message;
  Isolate.exit(
    port,
    parseUrlMetadata(source, baseUrl: baseUrl, reliableText: reliableText),
  );
}
