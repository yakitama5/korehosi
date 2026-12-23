import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/incoming_share.dart';
import '../value_object/shared_image.dart';

part 'shared_image_service.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
SharedImageStore sharedImageStore(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 共有された画像の一時保存
abstract interface class SharedImageStore {
  /// [sourcePath]の画像を検証して取り込む
  Future<SharedImageImport> import(IncomingShareId id, String sourcePath);

  /// 取り込んだ画像の場所。ファイルがなければnull。
  String? pathOf(IncomingShareId id, SharedImage image);

  /// [ids]以外の画像を削除する
  Future<void> retain(Set<IncomingShareId> ids);
}
