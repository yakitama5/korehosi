// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'shared_image_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(sharedImageStore)
final sharedImageStoreProvider = SharedImageStoreProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class SharedImageStoreProvider
    extends
        $FunctionalProvider<
          SharedImageStore,
          SharedImageStore,
          SharedImageStore
        >
    with $Provider<SharedImageStore> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  SharedImageStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedImageStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedImageStoreHash();

  @$internal
  @override
  $ProviderElement<SharedImageStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SharedImageStore create(Ref ref) {
    return sharedImageStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedImageStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedImageStore>(value),
    );
  }
}

String _$sharedImageStoreHash() => r'e12c6aa7f111a4ca133f7ccc41d1b5196d3c2369';
