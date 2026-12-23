import 'package:packages_domain/item.dart';

import 'metadata_parser.dart';

/// Webで解析する文字数の上限
///
/// Isolateを使えず解析を途中で止められないため、画面が固まらない長さにする。
const int webMetadataMaxLength = 32 * 1024;

/// 先頭の[webMetadataMaxLength]文字だけを解析する。[abort]は使えない。
Future<UrlMetadata> parseUrlMetadataUntil(
  Future<void> abort,
  String source, {
  required Uri baseUrl,
  required bool reliableText,
}) async => parseUrlMetadata(
  source.length > webMetadataMaxLength
      ? source.substring(0, webMetadataMaxLength)
      : source,
  baseUrl: baseUrl,
  reliableText: reliableText,
);
