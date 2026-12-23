import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_session_repository.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
UserSessionRepository userSessionRepository(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// ユーザーセッションに関するサービス
abstract class UserSessionRepository {
  /// キャッシュ上に保存された現在のグループIDを取得
  GroupId? fetchCurrentGroupId();

  /// キャッシュ上に現在のグループIDを設定
  Future<void> setCurrentGroupId({required GroupId groupId});

  /// キャッシュ上に現在のグループIDを削除
  Future<void> removeCurrentGroupId();

  /// この端末で最後に登録したトークンを取得
  String? fetchRegisteredToken({required UserId userId});

  /// 前回のトークン更新タイムスタンプを取得
  ///
  /// 最後に登録したトークンが[token]と異なる場合はnull。
  DateTime? fetchTokenTimestamp({
    required UserId userId,
    required String token,
  });

  /// タイムスタンプの更新を行う
  Future<void> updateTokenTimestamp({
    required UserId userId,
    required String token,
    required DateTime dateTime,
  });

  /// タイムスタンプの削除を行う
  Future<void> removeTokenTimestamp({required UserId userId});

  /// ログアウト後、端末のトークンの無効化が済んでいないか否か
  bool fetchTokenReleasePending();

  /// トークンの無効化が済んでいないか否かを更新
  Future<void> updateTokenReleasePending({required bool pending});

  // ほしいもの一覧画面の表示形式を取得
  ViewLayout? fetchItemsPageViewLayout();

  /// ほしいもの一覧画面の表示形式を更新
  Future<void> updateItemsPageViewLayout({required ViewLayout viewLayout});
}
