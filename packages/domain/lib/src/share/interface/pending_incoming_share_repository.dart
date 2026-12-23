import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/incoming_share_state.dart';

part 'pending_incoming_share_repository.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
PendingIncomingShareStore pendingIncomingShareStore(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 受信の状態の永続化
abstract interface class PendingIncomingShareStore {
  /// 保存した状態を読み出す。読めない内容は削除して空を返す。
  IncomingShareState read();

  /// 状態を丸ごと置き換える。保存できなければ例外を投げる。
  Future<void> write(IncomingShareState state);
}
