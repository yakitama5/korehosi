import 'dart:async';

import 'package:packages_domain/common.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_usecase.g.dart';

/// イベントを送る。完了は待たず、取得や送信の失敗は本処理へ伝えない。
void trackEvent(Ref ref, AnalyticsEvent event) {
  Future<void> send() async {
    try {
      await ref.read(analyticsServiceProvider).logEvent(event);
    } on Object catch (_) {
      // 計測の失敗で操作を失敗させない
    }
  }

  unawaited(send());
}

/// 画面の操作を起点にするイベントの送信
@Riverpod(keepAlive: true)
AnalyticsUsecase analyticsUsecase(Ref ref) => AnalyticsUsecase(ref);

class AnalyticsUsecase {
  const AnalyticsUsecase(this.ref);

  final Ref ref;

  void track(AnalyticsEvent event) => trackEvent(ref, event);
}
