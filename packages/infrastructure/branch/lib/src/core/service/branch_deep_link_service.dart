import 'package:flutter_branch_sdk/flutter_branch_sdk.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod/riverpod.dart';

/// Branchのセッション情報から、開かれたリンクのURLを取り出す。
/// リンク経由でない場合やURLがない場合はnull。
Uri? parseBranchSessionLink(Map<dynamic, dynamic> data) {
  final url = data['\$canonical_url'];
  if (data['+clicked_branch_link'] != true || url is! String) {
    return null;
  }
  return Uri.tryParse(url);
}

/// 共有リンクのコンテンツ情報を組み立てる
///
/// 招待は検索対象にしないため、indexは無効にする。
BranchUniversalObject buildBranchUniversalObject({
  required String canonicalIdentifier,
  required Uri uri,
  required String title,
  required String description,
  String? imageUrl,
}) => BranchUniversalObject(
  canonicalIdentifier: canonicalIdentifier,
  canonicalUrl: uri.toString(),
  title: title,
  contentDescription: description,
  imageUrl: imageUrl ?? '',
  contentMetadata: BranchContentMetaData(),
  publiclyIndex: false,
  locallyIndex: false,
);

class BranchDeepLinkService implements DeepLinkService {
  const BranchDeepLinkService(this.ref);

  final Ref ref;

  @override
  Future<String> buildLink({
    required Uri uri,
    required String title,
    required String description,
    String? imageUrl,
  }) async {
    final buo = buildBranchUniversalObject(
      canonicalIdentifier: uuid.v4(),
      uri: uri,
      title: title,
      description: description,
      imageUrl: imageUrl,
    );
    final lp = BranchLinkProperties(feature: 'sharing');

    try {
      final response = await FlutterBranchSdk.getShortUrl(
        buo: buo,
        linkProperties: lp,
      );

      if (!response.success) {
        throw const BusinessException(
          BusinessExceptionType.createDynamicLinkUnknown,
        );
      }
      logger.d('short url: ${response.result}');

      return response.result.toString();
    } on Exception catch (_) {
      throw const BusinessException(
        BusinessExceptionType.createDynamicLinkUnknown,
      );
    }
  }

  @override
  Stream<Uri> fetchDynamicLink() {
    return FlutterBranchSdk.listSession()
        .map(parseBranchSessionLink)
        .where((uri) => uri != null)
        .map((uri) => uri!);
  }

  @override
  Future<Uri?> fetchInitialLink() {
    // TODO(yakitama5): 不要か判断して元サービスから削除する
    throw UnimplementedError();
  }
}
