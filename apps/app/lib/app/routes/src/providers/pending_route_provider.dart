import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:packages_application/common.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pending_route_provider.g.dart';

final _shareLinkIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// 認証・登録後まで保持してよいrouteだけを、型付きrouteから作り直して返す。
/// それ以外はnull。
///
/// 入力のhostやqueryは使わないため、任意のURLへは移動できない。
/// 保持するrouteを増やす場合はここに分岐を足す。
String? resolvePendingLocation(Uri uri) {
  if (uri.pathSegments case ['share_link', final id]
      when _shareLinkIdPattern.hasMatch(id)) {
    return ShareLinkRouteData(id).location;
  }
  return null;
}

/// 認証・登録が終わるまで保持している遷移先
///
/// 招待IDは参加の権限そのものなので、端末には保存せずメモリだけに持つ。
@Riverpod(keepAlive: true)
class PendingRoute extends _$PendingRoute {
  /// 利用を始めた遷移先
  String? _consumed;

  /// 招待を開いたことを計測済みで、招待画面がまだ処理していない遷移先
  String? _counted;

  @override
  String? build() => null;

  /// 開かれたリンクを保持する(新しいリンクを優先する)
  void hold(Uri uri) {
    final location = resolvePendingLocation(uri);
    if (location != null) {
      _consumed = null;
      // 保持中に同じリンクを開き直した分は数えない
      if (state != location) {
        _counted = location;
        trackEvent(ref, const InviteOpened());
      }
      state = location;
    }
  }

  /// 招待画面が処理を始める時の計測
  ///
  /// 保持した時に数えた招待は、認証後の再開も含めて数え直さない。
  void countOpen(String location) {
    if (_counted == location) {
      _counted = null;
      return;
    }
    trackEvent(ref, const InviteOpened());
  }

  /// redirectで離れる画面を保持する
  ///
  /// 利用を始めた遷移先は、認証が切れても改めて保持しない。
  void holdRedirected(Uri uri) {
    if (resolvePendingLocation(uri) != _consumed) {
      hold(uri);
    }
  }

  /// 遷移先の利用を始める
  void consume(String location) {
    _consumed = location;
    state = null;
  }

  void clear() {
    _counted = null;
    state = null;
  }
}
