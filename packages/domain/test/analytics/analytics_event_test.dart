import 'package:packages_domain/common.dart';
import 'package:test/test.dart';

void main() {
  // `documents/analytics-events.md`の契約
  final events = <AnalyticsEvent, (String, Map<String, String>)>{
    const IncomingShareReceived(
      inputSource: ShareInputSource.androidSend,
      result: ShareReceiveResult.noUrl,
      launch: ShareLaunch.cold,
    ): (
      'incoming_share_received',
      {'input_source': 'android_send', 'result': 'no_url', 'launch': 'cold'},
    ),
    const ShareDraftShown(
      inputSource: ShareInputSource.iosShareExtension,
      authPath: ShareAuthPath.afterGroupSelect,
    ): (
      'share_draft_shown',
      {
        'input_source': 'ios_share_extension',
        'auth_path': 'after_group_select',
      },
    ),
    const MetadataFetchResult(
      result: MetadataResult.partial,
      durationBucket: DurationBucket.from1To3s,
    ): (
      'metadata_fetch_result',
      {'result': 'partial', 'duration_bucket': '1_3s'},
    ),
    const ItemCreateCompleted(
      inputSource: ItemInputSource.share,
      result: ItemCreateResult.limit,
    ): (
      'item_create_completed',
      {'input_source': 'share', 'result': 'limit'},
    ),
    const PurchaseReserveResult(
      entry: PurchaseEntry.detail,
      result: PurchaseReserveOutcome.conflict,
    ): (
      'purchase_reserve_result',
      {'entry': 'detail', 'result': 'conflict'},
    ),
    const WanterFilterApplied(action: WanterFilterAction.clear): (
      'wanter_filter_applied',
      {'action': 'clear'},
    ),
    const InviteOpened(): ('invite_opened', {}),
    const InviteJoinResult(result: InviteJoinOutcome.overLimit): (
      'invite_join_result',
      {'result': 'over_limit'},
    ),
    const ItemDetailViewed(): ('item_detail_viewed', {}),
  };

  for (final MapEntry(key: event, value: (name, parameters))
      in events.entries) {
    test(name, () {
      expect(event.name, name);
      expect(event.parameters, parameters);
      expect(name.length, lessThanOrEqualTo(40));
    });
  }

  test('every value is a fixed snake_case word', () {
    final values = [
      for (final e in ShareInputSource.values) e.value,
      for (final e in ShareReceiveResult.values) e.value,
      for (final e in ShareLaunch.values) e.value,
      for (final e in ShareAuthPath.values) e.value,
      for (final e in MetadataResult.values) e.value,
      for (final e in DurationBucket.values) e.value,
      for (final e in ItemInputSource.values) e.value,
      for (final e in ItemCreateResult.values) e.value,
      for (final e in PurchaseEntry.values) e.value,
      for (final e in PurchaseReserveOutcome.values) e.value,
      for (final e in WanterFilterAction.values) e.value,
      for (final e in InviteJoinOutcome.values) e.value,
    ];

    for (final value in values) {
      expect(value, matches(RegExp(r'^[a-z0-9_]+$')));
    }
  });

  test('durations are grouped at 1, 3 and 10 seconds', () {
    final buckets = [
      for (final ms in [0, 999, 1000, 2999, 3000, 9999, 10000])
        DurationBucket.from(Duration(milliseconds: ms)).value,
    ];

    expect(buckets, [
      'lt_1s',
      'lt_1s',
      '1_3s',
      '1_3s',
      '3_10s',
      '3_10s',
      'gte_10s',
    ]);
  });

  test('a screen keeps only registered templates', () {
    expect(
      AnalyticsScreen.fromTemplate('/items/item/:itemId').template,
      '/items/item/:itemId',
    );
    for (final path in [null, '', '/items/item/SECRET-ID']) {
      expect(AnalyticsScreen.fromTemplate(path), AnalyticsScreen.unknown);
    }
  });
}
