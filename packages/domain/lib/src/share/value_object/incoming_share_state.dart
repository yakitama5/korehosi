import 'package:freezed_annotation/freezed_annotation.dart';

import 'incoming_share.dart';

part 'incoming_share_state.freezed.dart';

/// 端末に保存する受信の状態
///
/// 1回の書き込みで丸ごと置き換える。
@freezed
abstract class IncomingShareState with _$IncomingShareState {
  const factory IncomingShareState({
    /// まだ作成フォームへ引き渡していない受信
    IncomingShare? pending,

    /// 作成フォームへ引き渡した下書き
    IncomingShare? draft,

    /// 判定済みの受信IDと受信時刻
    @Default(<IncomingShareId, DateTime>{})
    Map<IncomingShareId, DateTime> handled,
  }) = _IncomingShareState;
}
