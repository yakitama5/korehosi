// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'analytics_usecase.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 画面の操作を起点にするイベントの送信

@ProviderFor(analyticsUsecase)
final analyticsUsecaseProvider = AnalyticsUsecaseProvider._();

/// 画面の操作を起点にするイベントの送信

final class AnalyticsUsecaseProvider
    extends
        $FunctionalProvider<
          AnalyticsUsecase,
          AnalyticsUsecase,
          AnalyticsUsecase
        >
    with $Provider<AnalyticsUsecase> {
  /// 画面の操作を起点にするイベントの送信
  AnalyticsUsecaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsUsecaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsUsecaseHash();

  @$internal
  @override
  $ProviderElement<AnalyticsUsecase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AnalyticsUsecase create(Ref ref) {
    return analyticsUsecase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsUsecase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsUsecase>(value),
    );
  }
}

String _$analyticsUsecaseHash() => r'1a2b65771803e9fb996b279b0d3ff0b0ef137a83';
