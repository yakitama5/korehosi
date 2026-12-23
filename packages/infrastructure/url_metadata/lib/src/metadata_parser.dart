import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;
import 'package:packages_domain/item.dart';

import 'url_guard.dart';

const _maxUrlLength = 2048;

/// HTMLから商品名と画像の候補を読み取る
///
/// 相対URLは[baseUrl](リダイレクト後のURL)を基準にする。
/// [reliableText]がfalseの場合は、文字化けする値を使わない。
UrlMetadata parseUrlMetadata(
  String source, {
  required Uri baseUrl,
  bool reliableText = true,
}) {
  final document = html.parse(source);
  final metas = <String, String>{};
  for (final meta in document.getElementsByTagName('meta')) {
    final content = meta.attributes['content']?.trim();
    if (content == null || content.isEmpty) {
      continue;
    }
    for (final name in ['property', 'name']) {
      final key = meta.attributes[name]?.trim().toLowerCase();
      if (key != null) {
        metas.putIfAbsent(key, () => content);
      }
    }
  }

  final title = reliableText
      ? [
          metas['og:title'],
          metas['twitter:title'],
          document.querySelector('title')?.text,
        ].map(_text).nonNulls.firstOrNull
      : null;

  String? url(String? value) =>
      _url(value, baseUrl: baseUrl, asciiOnly: !reliableText);
  return UrlMetadata(
    title: title,
    imageUrl:
        url(metas['og:image:secure_url']) ??
        url(metas['og:image']) ??
        url(metas['twitter:image']) ??
        _jsonLdImages(document).map(url).nonNulls.firstOrNull,
    canonicalUrl:
        url(
          document
              .querySelector('link[rel="canonical"]')
              ?.attributes['href'],
        ) ??
        url(metas['og:url']),
  );
}

String? _text(String? value) {
  // 復号できなかった文字を含む値は使わない
  if (value == null || value.contains('\uFFFD')) {
    return null;
  }
  final text = value
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '')
      .trim();
  return text.isEmpty ? null : text;
}

String? _url(String? value, {required Uri baseUrl, required bool asciiOnly}) {
  final trimmed = value?.trim();
  if (trimmed == null ||
      trimmed.isEmpty ||
      (asciiOnly && trimmed.codeUnits.any((e) => e > 0x7F))) {
    return null;
  }
  final reference = Uri.tryParse(trimmed);
  if (reference == null) {
    return null;
  }
  final Uri resolved;
  try {
    resolved = baseUrl.resolveUri(reference);
  } on FormatException {
    return null;
  }
  final result = resolved.toString();
  return isFetchableUrl(resolved) && result.length <= _maxUrlLength
      ? result
      : null;
}

/// JSON-LDの`image`だけを読む。読めない内容は無視する。
Iterable<String> _jsonLdImages(Document document) sync* {
  for (final script in document.querySelectorAll(
    'script[type="application/ld+json"]',
  )) {
    final Object? json;
    try {
      json = jsonDecode(script.text);
    } on Object {
      continue;
    }
    final nodes = switch (json) {
      final List<Object?> list => list,
      {'@graph': final List<Object?> graph} => graph,
      _ => [json],
    };
    for (final node in nodes) {
      if (node case {'image': final Object? image}) {
        for (final value in image is List<Object?> ? image : [image]) {
          if (value is String) {
            yield value;
          } else if (value case {'url': final String url}) {
            yield url;
          }
        }
      }
    }
  }
}
