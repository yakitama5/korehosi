/// 商品ページから読み取った情報
///
/// ページ側が任意の値を書けるため、[canonicalUrl]は入力したURLの
/// 置き換えや重複の判定には使わない。
class UrlMetadata {
  const UrlMetadata({this.title, this.imageUrl, this.canonicalUrl});

  final String? title;
  final String? imageUrl;
  final String? canonicalUrl;

  @override
  bool operator ==(Object other) =>
      other is UrlMetadata &&
      other.title == title &&
      other.imageUrl == imageUrl &&
      other.canonicalUrl == canonicalUrl;

  @override
  int get hashCode => Object.hash(title, imageUrl, canonicalUrl);

  /// URLや商品名をログに残さない
  @override
  String toString() =>
      'UrlMetadata(title: ${title != null}, image: ${imageUrl != null})';
}

/// 情報を読み取れなかった理由
enum UrlMetadataFailure { timeout, offline, unsupported, failed }

sealed class UrlMetadataResult {
  const UrlMetadataResult();
}

final class UrlMetadataSuccess extends UrlMetadataResult {
  const UrlMetadataSuccess(this.metadata);

  final UrlMetadata metadata;

  @override
  String toString() => 'UrlMetadataSuccess($metadata)';
}

final class UrlMetadataError extends UrlMetadataResult {
  const UrlMetadataError(this.failure);

  final UrlMetadataFailure failure;

  @override
  String toString() => 'UrlMetadataError(${failure.name})';
}
