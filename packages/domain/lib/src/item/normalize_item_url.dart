/// 同じ商品のURLかを比べるための形
///
/// 規則は `documents/item-url-normalization.md` を参照。
String normalizeItemUrl(String url) {
  final trimmed = url.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return trimmed;
  }
  // schemeとhostの小文字化と、既定portの除去は`Uri`が行う
  var path = uri.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  final authority = uri.authority;
  final query = uri.hasQuery ? '?${uri.query}' : '';
  return '${uri.scheme}://$authority$path$query';
}
