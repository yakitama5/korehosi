// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'pending_route_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 認証・登録が終わるまで保持している遷移先
///
/// 招待IDは参加の権限そのものなので、端末には保存せずメモリだけに持つ。

@ProviderFor(PendingRoute)
final pendingRouteProvider = PendingRouteProvider._();

/// 認証・登録が終わるまで保持している遷移先
///
/// 招待IDは参加の権限そのものなので、端末には保存せずメモリだけに持つ。
final class PendingRouteProvider
    extends $NotifierProvider<PendingRoute, String?> {
  /// 認証・登録が終わるまで保持している遷移先
  ///
  /// 招待IDは参加の権限そのものなので、端末には保存せずメモリだけに持つ。
  PendingRouteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingRouteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingRouteHash();

  @$internal
  @override
  PendingRoute create() => PendingRoute();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$pendingRouteHash() => r'63199eaceb8633d9601e594bbee4908fe015dba2';

/// 認証・登録が終わるまで保持している遷移先
///
/// 招待IDは参加の権限そのものなので、端末には保存せずメモリだけに持つ。

abstract class _$PendingRoute extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
