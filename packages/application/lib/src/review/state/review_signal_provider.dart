import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'review_signal_provider.g.dart';

/// 価値のある操作を記録するたびに増える。画面側はこれを合図に依頼を検討する。
@Riverpod(keepAlive: true)
class ReviewSignal extends _$ReviewSignal {
  @override
  int build() => 0;

  void emit() => state++;
}
