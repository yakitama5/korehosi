import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_share/core.dart';
import 'package:packages_domain/share.dart';

const _channel = MethodChannel(incomingShareChannelName);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  Object? pending;

  setUp(() {
    calls.clear();
    pending = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      calls.add(call);
      return call.method == 'getPending' ? pending : null;
    });
  });
  tearDown(
    () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _channel,
      null,
    ),
  );

  Map<String, Object?> entry(String id) => {
    'v': 1,
    'kind': 'text',
    'id': id,
    'receivedAt': 1000,
    'source': 'android_send',
    'text': 'https://example.com',
  };

  test('reads entries and acks the ones it cannot handle', () async {
    pending = [
      entry('ok'),
      {...entry('future version'), 'v': 2},
      {...entry('video'), 'kind': 'video'},
      {...entry('source'), 'source': 'other'},
      {...entry('type'), 'receivedAt': 'now'},
      entry('missing')..remove('text'),
      {'id': 1},
      'broken',
    ];

    final shares = await MethodChannelIncomingShareReceiver().fetchPending();

    expect(shares, [
      RawIncomingShare(
        v: 1,
        kind: 'text',
        id: IncomingShareId('ok'),
        receivedAt: DateTime.fromMillisecondsSinceEpoch(1000),
        source: IncomingShareSource.androidSend,
        text: 'https://example.com',
      ),
    ]);
    expect(
      [
        for (final call in calls.where((c) => c.method == 'ack'))
          (call.arguments as Map<Object?, Object?>)['id'],
      ],
      ['future version', 'video', 'source', 'type', 'missing'],
    );
  });

  test('reads image entries with or without text', () async {
    pending = [
      entry('image')
        ..['kind'] = 'image'
        ..remove('text')
        ..['imagePath'] = '/pending/a',
      entry('large')
        ..['kind'] = 'image'
        ..['imageError'] = 'too_large',
    ];

    final shares = await MethodChannelIncomingShareReceiver().fetchPending();

    expect(shares[0].kind, imageShareKind);
    expect(shares[0].text, '');
    expect(shares[0].imagePath, '/pending/a');
    expect(shares[0].imageError, isNull);
    expect(shares[1].imageError, SharedImageFailure.tooLarge);
    expect(calls.where((c) => c.method == 'ack'), isEmpty);
  });

  test('clears the native entries', () async {
    await MethodChannelIncomingShareReceiver().clear();
    expect(calls.single.method, 'clear');
  });

  test('notifies arrivals', () async {
    final receiver = MethodChannelIncomingShareReceiver();
    var count = 0;
    final subscription = receiver.arrivals.listen((_) => count++);

    await binding.defaultBinaryMessenger.handlePlatformMessage(
      incomingShareChannelName,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onIncomingShare'),
      ),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);

    expect(count, 1);
    await subscription.cancel();
  });

  testWidgets('stops waiting for a native that does not answer', (
    tester,
  ) async {
    final never = Completer<Object?>();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _channel,
      (_) => never.future,
    );
    Object? error;
    unawaited(
      MethodChannelIncomingShareReceiver()
          .ack(IncomingShareId('a'))
          .catchError((Object e) => error = e),
    );

    await tester.pump(incomingShareTimeout);

    expect(error, isA<TimeoutException>());
  });

  test('receives nothing without a native implementation or on web', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    for (final receiver in [
      MethodChannelIncomingShareReceiver(),
      MethodChannelIncomingShareReceiver(isWeb: true),
    ]) {
      expect(await receiver.fetchPending(), isEmpty);
      await receiver.ack(IncomingShareId('a'));
      await receiver.clear();
    }
  });
}
