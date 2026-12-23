import 'package:freezed_annotation/freezed_annotation.dart';

import 'shared_image.dart';

part 'incoming_share.freezed.dart';

/// 画像を含む受信の種別
const imageShareKind = 'image';

/// native が受信1回ごとに採番するID
extension type IncomingShareId(String value) {}

/// 共有の受け口
enum IncomingShareSource {
  androidSend('android_send'),
  iosShareExtension('ios_share_extension');

  const IncomingShareSource(this.wireName);

  /// native との受け渡しと永続化で使う名前
  final String wireName;

  static IncomingShareSource? byWireName(Object? wireName) {
    for (final source in values) {
      if (source.wireName == wireName) {
        return source;
      }
    }
    return null;
  }
}

/// native から受け取る生データ
@freezed
abstract class RawIncomingShare with _$RawIncomingShare {
  const factory RawIncomingShare({
    required int v,
    required String kind,
    required IncomingShareId id,
    required DateTime receivedAt,
    required IncomingShareSource source,
    required String text,

    /// nativeが保留している画像の場所
    String? imagePath,

    /// nativeが画像を保留できなかった理由
    SharedImageFailure? imageError,
  }) = _RawIncomingShare;

  const RawIncomingShare._();

  // 共有されたテキストはログや例外に出さない
  @override
  String toString() => 'RawIncomingShare(source: ${source.wireName})';
}

/// URLを取り出し、画像を取り込んだ後の受信
@freezed
abstract class IncomingShare with _$IncomingShare {
  @Assert('url != null || image != null')
  const factory IncomingShare({
    required IncomingShareId id,
    required DateTime receivedAt,
    required IncomingShareSource source,
    Uri? url,
    SharedImage? image,
  }) = _IncomingShare;

  const IncomingShare._();

  // 共有されたURLはログや例外に出さない
  @override
  String toString() => 'IncomingShare(source: ${source.wireName})';
}
