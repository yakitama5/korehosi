import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/url_metadata.dart';

part 'url_metadata_service.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
UrlMetadataService urlMetadataService(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 商品ページの情報を読み取る
abstract interface class UrlMetadataService {
  /// 例外は投げずに結果で返す。
  /// [abortTrigger]が完了した場合は通信を中断する。
  Future<UrlMetadataResult> fetch(Uri url, {Future<void>? abortTrigger});
}
