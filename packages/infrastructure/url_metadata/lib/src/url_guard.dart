/// 端末から接続してよいURLか
///
/// 名前解決の結果が端末の内部を向くホストは対象にできない。
bool isFetchableUrl(Uri url) {
  if (url.scheme != 'http' && url.scheme != 'https') {
    return false;
  }
  if (url.userInfo.isNotEmpty) {
    return false;
  }
  var host = url.host.toLowerCase();
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  if (host.isEmpty ||
      host == 'localhost' ||
      host.endsWith('.localhost') ||
      host.endsWith('.local') ||
      host.endsWith('.lan') ||
      host.endsWith('.internal') ||
      // ドットのない名前は、LAN内の機器を指す
      !host.contains('.') && !host.contains(':')) {
    return false;
  }
  if (host.contains(':')) {
    return _isPublicIPv6(host);
  }
  // 末尾が数値のホストはIPv4として解決されるため、4つ組の10進数だけを認める
  final last = host.split('.').last;
  if (RegExp(r'^(\d+|0x[0-9a-f]*)$').hasMatch(last)) {
    final parts = host.split('.');
    if (parts.length != 4 ||
        parts.any((e) => !RegExp(r'^(0|[1-9]\d{0,2})$').hasMatch(e))) {
      return false;
    }
    final bytes = parts.map(int.parse).toList();
    return bytes.every((e) => e <= 255) && _isPublicIPv4(bytes);
  }
  return true;
}

bool _isPublicIPv4(List<int> bytes) {
  final [a, b, c, _] = bytes;
  return !(a == 0 ||
      a == 10 ||
      a == 127 ||
      a >= 224 ||
      (a == 100 && b >= 64 && b <= 127) ||
      (a == 169 && b == 254) ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168) ||
      (a == 192 && b == 0 && c == 0) ||
      (a == 198 && (b == 18 || b == 19)));
}

bool _isPublicIPv6(String host) {
  final List<int> bytes;
  try {
    bytes = Uri.parseIPv6Address(host);
  } on FormatException {
    return false;
  }
  bool zero(int from, int to) =>
      bytes.sublist(from, to).every((e) => e == 0);
  // IPv4を埋め込んだ形式は、IPv4として判定する
  final embedded =
      (zero(0, 10) && bytes[10] == 0xff && bytes[11] == 0xff) ||
      (bytes[0] == 0 &&
          bytes[1] == 0x64 &&
          bytes[2] == 0xff &&
          bytes[3] == 0x9b &&
          zero(4, 12));
  if (embedded) {
    return _isPublicIPv4(bytes.sublist(12));
  }
  // 6to4は、埋め込まれたIPv4へ届く
  if (bytes[0] == 0x20 && bytes[1] == 0x02) {
    return _isPublicIPv4(bytes.sublist(2, 6));
  }
  // グローバルユニキャスト(2000::/3)だけを認める
  return bytes[0] & 0xe0 == 0x20;
}
