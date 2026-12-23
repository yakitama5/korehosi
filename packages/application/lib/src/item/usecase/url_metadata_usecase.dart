import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'url_metadata_usecase.g.dart';

@Riverpod(keepAlive: true)
UrlMetadataUsecase urlMetadataUsecase(Ref ref) => UrlMetadataUsecase(ref);

/// 商品ページの情報に関するユースケース
class UrlMetadataUsecase {
  UrlMetadataUsecase(this.ref);

  final Ref ref;

  Future<UrlMetadataResult> fetch(Uri url, {Future<void>? abortTrigger}) => ref
      .read(urlMetadataServiceProvider)
      .fetch(url, abortTrigger: abortTrigger);
}
