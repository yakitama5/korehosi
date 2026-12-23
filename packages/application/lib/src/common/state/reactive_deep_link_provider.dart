import 'package:packages_domain/common.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reactive_deep_link_provider.g.dart';

/// 受け取ったディープリンク
///
/// 同じURLを開き直した場合も通知されるよう、`==`を定義しない。
class DeepLinkEvent {
  DeepLinkEvent(this.uri);

  final Uri uri;
}

/// ディープリンク(購読)
@riverpod
Stream<DeepLinkEvent> reactiveDeepLink(Ref ref) => ref
    .read(deepLinkServiceProvider)
    .fetchDynamicLink()
    .map(DeepLinkEvent.new);
