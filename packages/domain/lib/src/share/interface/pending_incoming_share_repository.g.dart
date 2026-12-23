// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'pending_incoming_share_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(pendingIncomingShareStore)
final pendingIncomingShareStoreProvider = PendingIncomingShareStoreProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class PendingIncomingShareStoreProvider
    extends
        $FunctionalProvider<
          PendingIncomingShareStore,
          PendingIncomingShareStore,
          PendingIncomingShareStore
        >
    with $Provider<PendingIncomingShareStore> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  PendingIncomingShareStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingIncomingShareStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingIncomingShareStoreHash();

  @$internal
  @override
  $ProviderElement<PendingIncomingShareStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PendingIncomingShareStore create(Ref ref) {
    return pendingIncomingShareStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PendingIncomingShareStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PendingIncomingShareStore>(value),
    );
  }
}

String _$pendingIncomingShareStoreHash() =>
    r'78c25f58d82e214ed4852d0fbd75a97ac3522f5d';
