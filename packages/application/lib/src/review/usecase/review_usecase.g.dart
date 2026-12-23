// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'review_usecase.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reviewUsecase)
final reviewUsecaseProvider = ReviewUsecaseProvider._();

final class ReviewUsecaseProvider
    extends $FunctionalProvider<ReviewUsecase, ReviewUsecase, ReviewUsecase>
    with $Provider<ReviewUsecase> {
  ReviewUsecaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewUsecaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewUsecaseHash();

  @$internal
  @override
  $ProviderElement<ReviewUsecase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReviewUsecase create(Ref ref) {
    return reviewUsecase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewUsecase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewUsecase>(value),
    );
  }
}

String _$reviewUsecaseHash() => r'42f5dc11a50c6f47489d65a7a81aea217a0c39d6';
