// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'review_prompt_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(reviewPromptRepository)
final reviewPromptRepositoryProvider = ReviewPromptRepositoryProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class ReviewPromptRepositoryProvider
    extends
        $FunctionalProvider<
          ReviewPromptRepository,
          ReviewPromptRepository,
          ReviewPromptRepository
        >
    with $Provider<ReviewPromptRepository> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  ReviewPromptRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewPromptRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewPromptRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReviewPromptRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReviewPromptRepository create(Ref ref) {
    return reviewPromptRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewPromptRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewPromptRepository>(value),
    );
  }
}

String _$reviewPromptRepositoryHash() =>
    r'd9eb72920574b6e82b1be233fcd79775077cae6b';
