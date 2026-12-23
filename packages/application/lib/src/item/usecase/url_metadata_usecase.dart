import 'dart:async';

import 'package:packages_application/src/common/usecase/analytics_usecase.dart';
import 'package:packages_application/src/share/state/clock_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'url_metadata_usecase.g.dart';

@Riverpod(keepAlive: true)
UrlMetadataUsecase urlMetadataUsecase(Ref ref) => UrlMetadataUsecase(ref);

/// 商品ページの情報に関するユースケース
class UrlMetadataUsecase {
  UrlMetadataUsecase(this.ref);

  final Ref ref;

  /// 取得して、結果を1回だけ送る。中断した取得は数えない。
  Future<UrlMetadataResult> fetch(Uri url, {Future<void>? abortTrigger}) async {
    var aborted = false;
    unawaited(abortTrigger?.then((_) => aborted = true));
    final now = ref.read(clockProvider);
    final startedAt = now();
    var outcome = MetadataResult.failed;
    try {
      final result = await ref
          .read(urlMetadataServiceProvider)
          .fetch(url, abortTrigger: abortTrigger);
      outcome = _outcomeOf(result);
      return result;
    } finally {
      if (!aborted) {
        trackEvent(
          ref,
          MetadataFetchResult(
            result: outcome,
            durationBucket: DurationBucket.from(now().difference(startedAt)),
          ),
        );
      }
    }
  }

  MetadataResult _outcomeOf(UrlMetadataResult result) => switch (result) {
    UrlMetadataSuccess(:final metadata) => switch ((
      metadata.title != null,
      metadata.imageUrl != null,
    )) {
      (true, true) => MetadataResult.success,
      (false, false) => MetadataResult.failed,
      _ => MetadataResult.partial,
    },
    UrlMetadataError(failure: UrlMetadataFailure.timeout) =>
      MetadataResult.timeout,
    UrlMetadataError() => MetadataResult.failed,
  };
}
