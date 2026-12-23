// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'reactive_deep_link_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ディープリンク(購読)

@ProviderFor(reactiveDeepLink)
final reactiveDeepLinkProvider = ReactiveDeepLinkProvider._();

/// ディープリンク(購読)

final class ReactiveDeepLinkProvider
    extends
        $FunctionalProvider<
          AsyncValue<DeepLinkEvent>,
          DeepLinkEvent,
          Stream<DeepLinkEvent>
        >
    with $FutureModifier<DeepLinkEvent>, $StreamProvider<DeepLinkEvent> {
  /// ディープリンク(購読)
  ReactiveDeepLinkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reactiveDeepLinkProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reactiveDeepLinkHash();

  @$internal
  @override
  $StreamProviderElement<DeepLinkEvent> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<DeepLinkEvent> create(Ref ref) {
    return reactiveDeepLink(ref);
  }
}

String _$reactiveDeepLinkHash() => r'b19562ebc0e96b1949d724670fbd62b6f5bfe436';
