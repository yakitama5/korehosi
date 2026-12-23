// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'notification_token_usecase.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(notificationTokenUsecase)
final notificationTokenUsecaseProvider = NotificationTokenUsecaseProvider._();

final class NotificationTokenUsecaseProvider
    extends
        $FunctionalProvider<
          NotificationTokenUsecase,
          NotificationTokenUsecase,
          NotificationTokenUsecase
        >
    with $Provider<NotificationTokenUsecase> {
  NotificationTokenUsecaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationTokenUsecaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationTokenUsecaseHash();

  @$internal
  @override
  $ProviderElement<NotificationTokenUsecase> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationTokenUsecase create(Ref ref) {
    return notificationTokenUsecase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationTokenUsecase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationTokenUsecase>(value),
    );
  }
}

String _$notificationTokenUsecaseHash() =>
    r'1f4a7669a40218ded206fd6d2d2252febb7a9060';
