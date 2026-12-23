/// 改善指標のイベント。
///
/// 契約は`documents/analytics-events.md`。
/// URL・商品名・ID・自由記述を送れないように、引数は専用のenumだけにする。
sealed class AnalyticsEvent {
  const AnalyticsEvent();

  /// イベント名
  String get name;

  /// parameter(`platform`は送信実装が付ける)
  Map<String, String> get parameters => const {};
}

/// 共有の受け口
enum ShareInputSource {
  androidSend('android_send'),
  iosShareExtension('ios_share_extension');

  const ShareInputSource(this.value);
  final String value;
}

enum ShareReceiveResult {
  accepted('accepted'),
  noUrl('no_url'),
  invalid('invalid');

  const ShareReceiveResult(this.value);
  final String value;
}

enum ShareLaunch {
  cold('cold'),
  warm('warm');

  const ShareLaunch(this.value);
  final String value;
}

enum ShareAuthPath {
  direct('direct'),
  afterAuth('after_auth'),
  afterGroupSelect('after_group_select');

  const ShareAuthPath(this.value);
  final String value;
}

enum MetadataResult {
  success('success'),
  partial('partial'),
  timeout('timeout'),
  failed('failed');

  const MetadataResult(this.value);
  final String value;
}

enum DurationBucket {
  lt1s('lt_1s'),
  from1To3s('1_3s'),
  from3To10s('3_10s'),
  gte10s('gte_10s');

  const DurationBucket(this.value);

  factory DurationBucket.from(Duration duration) => switch (duration) {
    < const Duration(seconds: 1) => lt1s,
    < const Duration(seconds: 3) => from1To3s,
    < const Duration(seconds: 10) => from3To10s,
    _ => gte10s,
  };

  final String value;
}

enum ItemInputSource {
  manual('manual'),
  share('share');

  const ItemInputSource(this.value);
  final String value;
}

enum ItemCreateResult {
  success('success'),
  failed('failed'),
  limit('limit');

  const ItemCreateResult(this.value);
  final String value;
}

enum PurchaseEntry {
  list('list'),
  detail('detail');

  const PurchaseEntry(this.value);
  final String value;
}

enum PurchaseReserveOutcome {
  success('success'),
  conflict('conflict'),
  failed('failed');

  const PurchaseReserveOutcome(this.value);
  final String value;
}

enum WanterFilterAction {
  apply('apply'),
  clear('clear');

  const WanterFilterAction(this.value);
  final String value;
}

enum InviteJoinOutcome {
  success('success'),
  alreadyJoined('already_joined'),
  expired('expired'),
  overLimit('over_limit'),
  invalid('invalid'),
  notAuth('not_auth'),
  failed('failed');

  const InviteJoinOutcome(this.value);
  final String value;
}

final class IncomingShareReceived extends AnalyticsEvent {
  const IncomingShareReceived({
    required this.inputSource,
    required this.result,
    required this.launch,
  });

  final ShareInputSource inputSource;
  final ShareReceiveResult result;
  final ShareLaunch launch;

  @override
  String get name => 'incoming_share_received';

  @override
  Map<String, String> get parameters => {
    'input_source': inputSource.value,
    'result': result.value,
    'launch': launch.value,
  };
}

final class ShareDraftShown extends AnalyticsEvent {
  const ShareDraftShown({required this.inputSource, required this.authPath});

  final ShareInputSource inputSource;
  final ShareAuthPath authPath;

  @override
  String get name => 'share_draft_shown';

  @override
  Map<String, String> get parameters => {
    'input_source': inputSource.value,
    'auth_path': authPath.value,
  };
}

final class MetadataFetchResult extends AnalyticsEvent {
  const MetadataFetchResult({
    required this.result,
    required this.durationBucket,
  });

  final MetadataResult result;
  final DurationBucket durationBucket;

  @override
  String get name => 'metadata_fetch_result';

  @override
  Map<String, String> get parameters => {
    'result': result.value,
    'duration_bucket': durationBucket.value,
  };
}

final class ItemCreateCompleted extends AnalyticsEvent {
  const ItemCreateCompleted({required this.inputSource, required this.result});

  final ItemInputSource inputSource;
  final ItemCreateResult result;

  @override
  String get name => 'item_create_completed';

  @override
  Map<String, String> get parameters => {
    'input_source': inputSource.value,
    'result': result.value,
  };
}

final class PurchaseReserveResult extends AnalyticsEvent {
  const PurchaseReserveResult({required this.entry, required this.result});

  final PurchaseEntry entry;
  final PurchaseReserveOutcome result;

  @override
  String get name => 'purchase_reserve_result';

  @override
  Map<String, String> get parameters => {
    'entry': entry.value,
    'result': result.value,
  };
}

final class WanterFilterApplied extends AnalyticsEvent {
  const WanterFilterApplied({required this.action});

  final WanterFilterAction action;

  @override
  String get name => 'wanter_filter_applied';

  @override
  Map<String, String> get parameters => {'action': action.value};
}

final class InviteOpened extends AnalyticsEvent {
  const InviteOpened();

  @override
  String get name => 'invite_opened';
}

final class InviteJoinResult extends AnalyticsEvent {
  const InviteJoinResult({required this.result});

  final InviteJoinOutcome result;

  @override
  String get name => 'invite_join_result';

  @override
  Map<String, String> get parameters => {'result': result.value};
}

final class ItemDetailViewed extends AnalyticsEvent {
  const ItemDetailViewed();

  @override
  String get name => 'item_detail_viewed';
}
