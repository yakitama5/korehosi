// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'url_metadata_usecase.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(urlMetadataUsecase)
final urlMetadataUsecaseProvider = UrlMetadataUsecaseProvider._();

final class UrlMetadataUsecaseProvider
    extends
        $FunctionalProvider<
          UrlMetadataUsecase,
          UrlMetadataUsecase,
          UrlMetadataUsecase
        >
    with $Provider<UrlMetadataUsecase> {
  UrlMetadataUsecaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'urlMetadataUsecaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$urlMetadataUsecaseHash();

  @$internal
  @override
  $ProviderElement<UrlMetadataUsecase> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UrlMetadataUsecase create(Ref ref) {
    return urlMetadataUsecase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UrlMetadataUsecase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UrlMetadataUsecase>(value),
    );
  }
}

String _$urlMetadataUsecaseHash() =>
    r'48545ddc08eb15eac0140f3307df45ba60bbc31f';
