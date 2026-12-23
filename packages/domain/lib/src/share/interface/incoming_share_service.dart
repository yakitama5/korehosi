import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/incoming_share.dart';

part 'incoming_share_service.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
IncomingShareReceiver incomingShareReceiver(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 他アプリから共有された内容の受け口
abstract interface class IncomingShareReceiver {
  /// 新着の合図
  Stream<void> get arrivals;

  /// native が保留している受信を、受信時刻の昇順で取得する
  Future<List<RawIncomingShare>> fetchPending();

  /// 保留している受信を1件削除する
  Future<void> ack(IncomingShareId id);

  /// 保留している受信をすべて削除する
  Future<void> clear();
}
