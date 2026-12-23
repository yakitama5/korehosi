import 'dart:convert';

import 'package:charset/charset.dart';

/// `reliable`がfalseの場合、ASCII以外の文字は読み取れていない
typedef DecodedHtml = ({String text, bool reliable});

/// 文字コードを BOM → content-type → 先頭のmeta → UTF-8 の順に決める
DecodedHtml decodeHtml(List<int> bytes, {String? contentType}) {
  if (bytes case [0xef, 0xbb, 0xbf, ...]) {
    return (text: _utf8(bytes.sublist(3)), reliable: true);
  }
  final utf16Bom = switch (bytes) {
    [0xff, 0xfe, ...] => Endian.little,
    [0xfe, 0xff, ...] => Endian.big,
    _ => null,
  };
  if (utf16Bom != null) {
    return (text: _utf16(bytes.sublist(2), utf16Bom), reliable: true);
  }

  final name = (_charsetOf(contentType) ?? _metaCharset(bytes))?.toLowerCase();
  switch (name) {
    case null || 'utf-8' || 'utf8' || 'us-ascii' || 'ascii':
      return (text: _utf8(bytes), reliable: true);
    case 'shift_jis' ||
        'shift-jis' ||
        'sjis' ||
        'x-sjis' ||
        'windows-31j' ||
        'ms_kanji' ||
        'cp932':
      return _multiByte(bytes, const ShiftJISDecoder(allowMalformed: true));
    case 'euc-jp' || 'x-euc-jp':
      return _multiByte(bytes, const EucJPDecoder(true));
    case 'iso-8859-1' || 'latin1' || 'windows-1252':
      return (text: latin1.decode(bytes), reliable: true);
    default:
      return (text: latin1.decode(bytes), reliable: false);
  }
}

enum Endian { little, big }

String _utf8(List<int> bytes) => utf8.decode(bytes, allowMalformed: true);

String _utf16(List<int> bytes, Endian endian) => String.fromCharCodes([
  for (var i = 0; i + 1 < bytes.length; i += 2)
    endian == Endian.little
        ? bytes[i] | bytes[i + 1] << 8
        : bytes[i] << 8 | bytes[i + 1],
]);

DecodedHtml _multiByte(List<int> bytes, Converter<List<int>, String> decoder) {
  // 打ち切った本文は、末尾の文字が欠けていることがある
  for (var drop = 0; drop < 3 && drop <= bytes.length; drop++) {
    try {
      return (
        text: decoder.convert(bytes.sublist(0, bytes.length - drop)),
        reliable: true,
      );
    } on Object {
      continue;
    }
  }
  return (text: latin1.decode(bytes), reliable: false);
}

String? _charsetOf(String? contentType) => contentType == null
    ? null
    : RegExp(
        'charset\\s*=\\s*["\']?([A-Za-z0-9_.:-]+)',
        caseSensitive: false,
      ).firstMatch(contentType)?.group(1);

String? _metaCharset(List<int> bytes) {
  final head = latin1.decode(
    bytes.length > 4096 ? bytes.sublist(0, 4096) : bytes,
  );
  return RegExp(
    '<meta[^>]*?charset\\s*=\\s*["\']?\\s*([A-Za-z0-9_.:-]+)',
    caseSensitive: false,
  ).firstMatch(head)?.group(1);
}
