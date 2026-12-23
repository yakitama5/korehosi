/// 走査するUTF-16コードユニット数
const sharedTextScanLength = 8192;

/// 受け付けるURLの最大文字数
const sharedUrlMaxLength = 2048;

/// 共有テキストからのURL抽出の結果 (ADR 0001)
sealed class SharedUrlResult {
  const SharedUrlResult();
}

class SharedUrlAccepted extends SharedUrlResult {
  const SharedUrlAccepted(this.url);

  final Uri url;

  // 共有されたURLはログや例外に出さない
  @override
  String toString() => 'SharedUrlAccepted';
}

/// URLがない
class SharedUrlNotFound extends SharedUrlResult {
  const SharedUrlNotFound();
}

/// URLはあるが受け付けられない
class SharedUrlInvalid extends SharedUrlResult {
  const SharedUrlInvalid();
}

final _candidatePattern = RegExp(
  r'https?://[^\s<>"]*',
  caseSensitive: false,
);
final _delimiterPattern = RegExp(r'[\s<>"]');

/// URLの末尾にあれば除く句読点
const _trailingPunctuation = '。、．，.,!?！？;:；：';

/// 閉じ括弧と対応する開き括弧
const _brackets = {
  ')': '(',
  '）': '（',
  '」': '「',
  '』': '『',
  ']': '[',
  '】': '【',
  '>': '<',
};

/// 共有テキストから最初の有効な `http/https` URL を取り出す
SharedUrlResult extractSharedUrl(String text) {
  final truncated = text.length > sharedTextScanLength;
  final scanned = truncated ? text.substring(0, sharedTextScanLength) : text;
  var found = false;

  for (final match in _candidatePattern.allMatches(scanned)) {
    // 走査範囲の切れ目をまたぐ候補は、途中で切れているので数えない
    if (truncated &&
        match.end == sharedTextScanLength &&
        !_delimiterPattern.hasMatch(text[sharedTextScanLength])) {
      continue;
    }
    found = true;

    final candidate = _trimTrailing(match.group(0)!);
    if (candidate.length > sharedUrlMaxLength) {
      continue;
    }
    final url = Uri.tryParse(candidate);
    if (url != null && url.host.isNotEmpty && url.userInfo.isEmpty) {
      return SharedUrlAccepted(url);
    }
  }

  return found ? const SharedUrlInvalid() : const SharedUrlNotFound();
}

/// 文章の一部として付いた末尾の句読点と、対応のない閉じ括弧を除く
String _trimTrailing(String candidate) {
  var url = candidate;
  while (url.isNotEmpty) {
    final last = url[url.length - 1];
    final opening = _brackets[last];
    final unmatched =
        opening != null && _count(url, last) > _count(url, opening);
    if (!unmatched && !_trailingPunctuation.contains(last)) {
      break;
    }
    url = url.substring(0, url.length - 1);
  }
  return url;
}

int _count(String value, String char) => char.allMatches(value).length;
