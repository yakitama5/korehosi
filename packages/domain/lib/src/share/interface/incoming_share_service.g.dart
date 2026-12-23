// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'incoming_share_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// DI用 (依存性逆転のためドメイン層に定義)

@ProviderFor(incomingShareReceiver)
final incomingShareReceiverProvider = IncomingShareReceiverProvider._();

/// DI用 (依存性逆転のためドメイン層に定義)

final class IncomingShareReceiverProvider
    extends
        $FunctionalProvider<
          IncomingShareReceiver,
          IncomingShareReceiver,
          IncomingShareReceiver
        >
    with $Provider<IncomingShareReceiver> {
  /// DI用 (依存性逆転のためドメイン層に定義)
  IncomingShareReceiverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'incomingShareReceiverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$incomingShareReceiverHash();

  @$internal
  @override
  $ProviderElement<IncomingShareReceiver> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IncomingShareReceiver create(Ref ref) {
    return incomingShareReceiver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IncomingShareReceiver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IncomingShareReceiver>(value),
    );
  }
}

String _$incomingShareReceiverHash() =>
    r'ba3a1f2b1783cd826e922dd290491d5849dc04e5';
