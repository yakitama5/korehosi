// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: type=lint, duplicate_ignore

part of 'item_search_index_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
///
/// 位置を調べるために新しいページを読み込むことはない。
/// 1ページ目だけは一覧が読み込むため監視する。

@ProviderFor(itemSearchIndex)
final itemSearchIndexProvider = ItemSearchIndexFamily._();

/// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
///
/// 位置を調べるために新しいページを読み込むことはない。
/// 1ページ目だけは一覧が読み込むため監視する。

final class ItemSearchIndexProvider
    extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
  ///
  /// 位置を調べるために新しいページを読み込むことはない。
  /// 1ページ目だけは一覧が読み込むため監視する。
  ItemSearchIndexProvider._({
    required ItemSearchIndexFamily super.from,
    required ItemId super.argument,
  }) : super(
         retry: null,
         name: r'itemSearchIndexProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$itemSearchIndexHash();

  @override
  String toString() {
    return r'itemSearchIndexProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    final argument = this.argument as ItemId;
    return itemSearchIndex(ref, itemId: argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ItemSearchIndexProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$itemSearchIndexHash() => r'b61df7d68835f88ccf137b07fe8855bd2a963647';

/// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
///
/// 位置を調べるために新しいページを読み込むことはない。
/// 1ページ目だけは一覧が読み込むため監視する。

final class ItemSearchIndexFamily extends $Family
    with $FunctionalFamilyOverride<int?, ItemId> {
  ItemSearchIndexFamily._()
    : super(
        retry: null,
        name: r'itemSearchIndexProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
  ///
  /// 位置を調べるために新しいページを読み込むことはない。
  /// 1ページ目だけは一覧が読み込むため監視する。

  ItemSearchIndexProvider call({required ItemId itemId}) =>
      ItemSearchIndexProvider._(argument: itemId, from: this);

  @override
  String toString() => r'itemSearchIndexProvider';
}
