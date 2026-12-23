import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/src/common/enum/preferences.dart';
import 'package:intl/intl.dart';
import 'package:packages_core/extension.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// FCMトークンタイムスタンプの日付形式
const _tokenTimestampFormat = 'yyyy-MM-dd';

/// `shared_preference`パッケージを利用したサービスの実装
class SharedPreferenceUserSessionRepository implements UserSessionRepository {
  const SharedPreferenceUserSessionRepository(this.ref);

  final Ref ref;

  @override
  GroupId? fetchCurrentGroupId() {
    final value = ref.watch(stringPreferenceProvider(Preferences.currentGroup));

    // 未設定の場合はNULLを返却
    if (value == Preferences.currentGroup.defaultValue) {
      return null;
    }

    return GroupId(value);
  }

  @override
  Future<void> setCurrentGroupId({required GroupId groupId}) => ref
      .watch(stringPreferenceProvider(Preferences.currentGroup).notifier)
      .update(groupId.value);

  @override
  Future<void> removeCurrentGroupId() => ref
      .watch(stringPreferenceProvider(Preferences.currentGroup).notifier)
      .remove();

  @override
  String? fetchRegisteredToken({required UserId userId}) =>
      _fetchTokenRecord(userId)?.token;

  @override
  DateTime? fetchTokenTimestamp({
    required UserId userId,
    required String token,
  }) {
    final record = _fetchTokenRecord(userId);
    return record?.token == token ? record?.updatedAt : null;
  }

  @override
  Future<void> updateTokenTimestamp({
    required UserId userId,
    required String token,
    required DateTime dateTime,
  }) {
    final formatter = DateFormat(_tokenTimestampFormat);
    return ref
        .watch(_tokenTimestampProvider(userId).notifier)
        .update('${formatter.format(dateTime)} $token');
  }

  @override
  Future<void> removeTokenTimestamp({required UserId userId}) =>
      ref.watch(_tokenTimestampProvider(userId).notifier).remove();

  @override
  bool fetchTokenReleasePending() =>
      ref
          .read(sharedPreferencesProvider)
          .getBool(Preferences.fcmTokenReleasePending.key) ??
      Preferences.fcmTokenReleasePending.defaultValue;

  // 画面の操作と並行して更新されるため、破棄され得るNotifierは介さない
  @override
  Future<void> updateTokenReleasePending({required bool pending}) => ref
      .read(sharedPreferencesProvider)
      .setBool(Preferences.fcmTokenReleasePending.key, pending);

  /// 取得・更新・削除で同じキーを使うため、ここだけで組み立てる
  StringWithStringFamilyPreferenceProvider _tokenTimestampProvider(
    UserId userId,
  ) => stringWithStringFamilyPreferenceProvider(
    Preferences.fcmTokenTimestamp,
    userId.value,
  );

  /// 「日付 トークン」の形式で保存した値を読み取る
  ({DateTime updatedAt, String token})? _fetchTokenRecord(UserId userId) {
    final value = ref.watch(_tokenTimestampProvider(userId));
    final separator = value.indexOf(' ');
    if (separator < 0) {
      return null;
    }

    final updatedAt = DateFormat(
      _tokenTimestampFormat,
    ).tryParse(value.substring(0, separator));
    return updatedAt == null
        ? null
        : (updatedAt: updatedAt, token: value.substring(separator + 1));
  }

  @override
  ViewLayout? fetchItemsPageViewLayout() {
    final prefValue = ref.watch(
      stringPreferenceProvider(Preferences.itemsViewLayout),
    );
    if (prefValue.isEmpty) {
      return null;
    }

    return ViewLayout.values.byNameOrNull(prefValue);
  }

  @override
  Future<void> updateItemsPageViewLayout({required ViewLayout viewLayout}) {
    return ref
        .watch(stringPreferenceProvider(Preferences.itemsViewLayout).notifier)
        .update(viewLayout.name);
  }
}
