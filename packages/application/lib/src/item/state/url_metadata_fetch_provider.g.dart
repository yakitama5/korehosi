// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'url_metadata_fetch_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// URLごとの商品ページの取得。使わなくなったら通信を中断する。

@ProviderFor(UrlMetadataFetch)
final urlMetadataFetchProvider = UrlMetadataFetchFamily._();

/// URLごとの商品ページの取得。使わなくなったら通信を中断する。
final class UrlMetadataFetchProvider
    extends $NotifierProvider<UrlMetadataFetch, UrlMetadataState> {
  /// URLごとの商品ページの取得。使わなくなったら通信を中断する。
  UrlMetadataFetchProvider._({
    required UrlMetadataFetchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'urlMetadataFetchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$urlMetadataFetchHash();

  @override
  String toString() {
    return r'urlMetadataFetchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  UrlMetadataFetch create() => UrlMetadataFetch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UrlMetadataState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UrlMetadataState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UrlMetadataFetchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$urlMetadataFetchHash() => r'a38ef12393fe42bc1246d1e596ecb7b6a08f1d46';

/// URLごとの商品ページの取得。使わなくなったら通信を中断する。

final class UrlMetadataFetchFamily extends $Family
    with
        $ClassFamilyOverride<
          UrlMetadataFetch,
          UrlMetadataState,
          UrlMetadataState,
          UrlMetadataState,
          String
        > {
  UrlMetadataFetchFamily._()
    : super(
        retry: null,
        name: r'urlMetadataFetchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// URLごとの商品ページの取得。使わなくなったら通信を中断する。

  UrlMetadataFetchProvider call(String url) =>
      UrlMetadataFetchProvider._(argument: url, from: this);

  @override
  String toString() => r'urlMetadataFetchProvider';
}

/// URLごとの商品ページの取得。使わなくなったら通信を中断する。

abstract class _$UrlMetadataFetch extends $Notifier<UrlMetadataState> {
  late final _$args = ref.$arg as String;
  String get url => _$args;

  UrlMetadataState build(String url);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UrlMetadataState, UrlMetadataState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UrlMetadataState, UrlMetadataState>,
              UrlMetadataState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
