// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'in_app_review_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(inAppReviewService)
final inAppReviewServiceProvider = InAppReviewServiceProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class InAppReviewServiceProvider
    extends
        $FunctionalProvider<
          InAppReviewService,
          InAppReviewService,
          InAppReviewService
        >
    with $Provider<InAppReviewService> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  InAppReviewServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inAppReviewServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inAppReviewServiceHash();

  @$internal
  @override
  $ProviderElement<InAppReviewService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InAppReviewService create(Ref ref) {
    return inAppReviewService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InAppReviewService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InAppReviewService>(value),
    );
  }
}

String _$inAppReviewServiceHash() =>
    r'a350f0e153a0d913c6a21fefb328b3207647e906';
