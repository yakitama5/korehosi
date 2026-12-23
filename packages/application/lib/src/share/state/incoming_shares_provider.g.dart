// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'incoming_shares_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 作成フォームに表示中の下書き。メモリだけに持つ。

@ProviderFor(ShownIncomingShare)
final shownIncomingShareProvider = ShownIncomingShareProvider._();

/// 作成フォームに表示中の下書き。メモリだけに持つ。
final class ShownIncomingShareProvider
    extends $NotifierProvider<ShownIncomingShare, IncomingShareId?> {
  /// 作成フォームに表示中の下書き。メモリだけに持つ。
  ShownIncomingShareProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shownIncomingShareProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shownIncomingShareHash();

  @$internal
  @override
  ShownIncomingShare create() => ShownIncomingShare();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IncomingShareId? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IncomingShareId?>(value),
    );
  }
}

String _$shownIncomingShareHash() =>
    r'7640439bed7169098bc77451ca92d22c6e99cf19';

/// 作成フォームに表示中の下書き。メモリだけに持つ。

abstract class _$ShownIncomingShare extends $Notifier<IncomingShareId?> {
  IncomingShareId? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IncomingShareId?, IncomingShareId?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IncomingShareId?, IncomingShareId?>,
              IncomingShareId?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 他アプリから共有された受信の状態
///
/// 状態と遷移は `documents/adr/0001-external-share-receiving.md` を参照。

@ProviderFor(IncomingShares)
final incomingSharesProvider = IncomingSharesProvider._();

/// 他アプリから共有された受信の状態
///
/// 状態と遷移は `documents/adr/0001-external-share-receiving.md` を参照。
final class IncomingSharesProvider
    extends $NotifierProvider<IncomingShares, IncomingShareState> {
  /// 他アプリから共有された受信の状態
  ///
  /// 状態と遷移は `documents/adr/0001-external-share-receiving.md` を参照。
  IncomingSharesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomingSharesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomingSharesHash();

  @$internal
  @override
  IncomingShares create() => IncomingShares();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IncomingShareState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IncomingShareState>(value),
    );
  }
}

String _$incomingSharesHash() => r'd90aee6d4efe65c487b622570ff2edd7ba44c1f7';

/// 他アプリから共有された受信の状態
///
/// 状態と遷移は `documents/adr/0001-external-share-receiving.md` を参照。

abstract class _$IncomingShares extends $Notifier<IncomingShareState> {
  IncomingShareState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IncomingShareState, IncomingShareState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IncomingShareState, IncomingShareState>,
              IncomingShareState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
