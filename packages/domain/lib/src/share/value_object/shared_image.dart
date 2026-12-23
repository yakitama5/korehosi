/// 受け付ける画像の大きさ。これ未満だけを扱う (Storage Rulesと同じ)
const int maxSharedImageBytes = 10 * 1024 * 1024;

/// 画像を受け付けられない理由
enum SharedImageFailure {
  tooLarge('too_large'),
  unsupported('unsupported'),
  unreadable('unreadable');

  const SharedImageFailure(this.wireName);

  /// nativeとの受け渡しで使う名前
  final String wireName;

  static SharedImageFailure? byWireName(Object? wireName) {
    for (final failure in values) {
      if (failure.wireName == wireName) {
        return failure;
      }
    }
    return null;
  }
}

/// アプリに取り込んだ共有の画像
class SharedImage {
  const SharedImage({required this.fileName, required this.mimeType});

  /// 受信ごとの保存先でのファイル名
  final String fileName;
  final String mimeType;

  @override
  bool operator ==(Object other) =>
      other is SharedImage &&
      other.fileName == fileName &&
      other.mimeType == mimeType;

  @override
  int get hashCode => Object.hash(fileName, mimeType);

  @override
  String toString() => 'SharedImage($mimeType)';
}

sealed class SharedImageImport {
  const SharedImageImport();
}

final class SharedImageImported extends SharedImageImport {
  const SharedImageImported(this.image);

  final SharedImage image;
}

final class SharedImageRejected extends SharedImageImport {
  const SharedImageRejected(this.failure);

  final SharedImageFailure failure;
}

/// 先頭のバイト列から判定した画像の形式。宣言されたMIMEは信用しない。
String? imageMimeTypeOf(List<int> bytes) {
  bool matches(int offset, String value) =>
      bytes.length >= offset + value.length &&
      String.fromCharCodes(bytes, offset, offset + value.length) == value;

  if (bytes case [0xff, 0xd8, 0xff, ...]) {
    return 'image/jpeg';
  }
  if (bytes case [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...]) {
    return 'image/png';
  }
  if (matches(0, 'GIF87a') || matches(0, 'GIF89a')) {
    return 'image/gif';
  }
  if (matches(0, 'RIFF') && matches(8, 'WEBP')) {
    return 'image/webp';
  }
  const heicBrands = ['heic', 'heix', 'hevc', 'heim', 'heis', 'mif1', 'msf1'];
  if (matches(4, 'ftyp') && heicBrands.any((brand) => matches(8, brand))) {
    return 'image/heic';
  }
  return null;
}
