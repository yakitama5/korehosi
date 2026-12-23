import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/review_prompt_state.dart';

part 'review_prompt_repository.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
ReviewPromptRepository reviewPromptRepository(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// レビュー依頼の記録。端末単位で持ち、ログアウトでは消さない。
abstract interface class ReviewPromptRepository {
  /// 未記録、または読めない場合はnull
  ReviewPromptState? load();

  /// 保存できない場合は例外を投げる
  Future<void> save(ReviewPromptState state);
}
