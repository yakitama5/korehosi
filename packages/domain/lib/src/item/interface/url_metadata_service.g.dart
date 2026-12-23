// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'url_metadata_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(urlMetadataService)
final urlMetadataServiceProvider = UrlMetadataServiceProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class UrlMetadataServiceProvider
    extends
        $FunctionalProvider<
          UrlMetadataService,
          UrlMetadataService,
          UrlMetadataService
        >
    with $Provider<UrlMetadataService> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  UrlMetadataServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'urlMetadataServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$urlMetadataServiceHash();

  @$internal
  @override
  $ProviderElement<UrlMetadataService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UrlMetadataService create(Ref ref) {
    return urlMetadataService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UrlMetadataService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UrlMetadataService>(value),
    );
  }
}

String _$urlMetadataServiceHash() =>
    r'505accb920ee7509c51758e7194aa48036447b3b';
