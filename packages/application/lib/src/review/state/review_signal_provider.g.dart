// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'review_signal_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 価値のある操作を記録するたびに増える。画面側はこれを合図に依頼を検討する。

@ProviderFor(ReviewSignal)
final reviewSignalProvider = ReviewSignalProvider._();

/// 価値のある操作を記録するたびに増える。画面側はこれを合図に依頼を検討する。
final class ReviewSignalProvider extends $NotifierProvider<ReviewSignal, int> {
  /// 価値のある操作を記録するたびに増える。画面側はこれを合図に依頼を検討する。
  ReviewSignalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewSignalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewSignalHash();

  @$internal
  @override
  ReviewSignal create() => ReviewSignal();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$reviewSignalHash() => r'b01e7cbc4c1a10be3781b4b110e760de90195a1c';

/// 価値のある操作を記録するたびに増える。画面側はこれを合図に依頼を検討する。

abstract class _$ReviewSignal extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
