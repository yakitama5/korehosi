import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/share.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  late _Env env;
  setUp(() => env = _Env());

  group('sync', () {
    test('saves the newest valid share and acks every entry', () async {
      env.receiver.entries = [
        env.raw('old', ago: const Duration(minutes: 3)),
        env.raw('new', ago: const Duration(minutes: 2)),
        env.raw('text', text: '欲しい物'),
        env.raw('bad', text: 'https://'),
        env.raw('expired', ago: const Duration(hours: 25)),
      ];

      final receipts = await env.shares.sync();

      expect(env.state.pending?.id, IncomingShareId('new'));
      expect(env.store.state, env.state);
      expect(env.receiver.acked, ['old', 'new', 'text', 'bad', 'expired']);
      expect(receipts.map((r) => r.outcome), [
        IncomingShareOutcome.accepted,
        IncomingShareOutcome.accepted,
        IncomingShareOutcome.noUrl,
        IncomingShareOutcome.invalid,
        IncomingShareOutcome.expired,
      ]);
      expect(receipts.every((r) => r.cold), isTrue);
    });

    test('marks only the first fetch of the process as cold', () async {
      await env.shares.sync();
      env.receiver.entries = [env.raw('a')];

      final receipts = await env.shares.sync();

      expect(receipts.single.cold, isFalse);
    });

    test('only acks an entry already saved before a crash', () async {
      env.receiver
        ..entries = [env.raw('a')]
        ..failAck = true;
      await env.shares.sync();
      await env.shares.handOver(IncomingShareId('a'));
      env.receiver.failAck = false;
      // プロセスを作り直す
      env.restart();

      final receipts = await env.shares.sync();

      expect(receipts, isEmpty);
      expect(env.state.pending, isNull);
      expect(env.state.draft?.id, IncomingShareId('a'));
      expect(env.receiver.acked, ['a']);
    });

    test('does not ack when saving fails', () async {
      env.receiver.entries = [env.raw('a')];
      env.store.fail = true;

      expect(await env.shares.sync(), isEmpty);
      expect(env.receiver.acked, isEmpty);
      expect(env.state.pending, isNull);

      env.store.fail = false;
      expect(await env.shares.sync(), hasLength(1));
      expect(env.state.pending?.id, IncomingShareId('a'));
      expect(env.receiver.acked, ['a']);
    });

    test('processes an entry once when called concurrently', () async {
      env.receiver.entries = [env.raw('a')];

      final results = await Future.wait([env.shares.sync(), env.shares.sync()]);

      expect(results.expand((r) => r), hasLength(1));
      expect(env.receiver.acked, ['a']);
    });

    test('returns nothing when fetching fails', () async {
      env.receiver.failFetch = true;
      expect(await env.shares.sync(), isEmpty);

      env.receiver
        ..failFetch = false
        ..entries = [env.raw('a')];
      expect((await env.shares.sync()).single.cold, isTrue);
    });
  });

  group('a new valid share', () {
    Future<void> arrive(String id) {
      env.receiver.entries = [env.raw(id)];
      return env.shares.sync();
    }

    test('replaces the pending one', () async {
      await arrive('a');
      await arrive('b');
      expect(env.state.pending?.id, IncomingShareId('b'));
    });

    test('waits while a draft is shown', () async {
      await arrive('a');
      await env.shares.handOver(IncomingShareId('a'));
      await arrive('b');
      await arrive('c');

      expect(env.state.draft?.id, IncomingShareId('a'));
      expect(env.state.pending?.id, IncomingShareId('c'));
      expect(env.shown, IncomingShareId('a'));
    });

    test('replaces a held draft on hand over', () async {
      await arrive('a');
      await env.shares.handOver(IncomingShareId('a'));
      env.release('a');
      await arrive('b');
      expect(env.state.draft?.id, IncomingShareId('a'));
      expect(env.state.pending?.id, IncomingShareId('b'));

      await env.shares.handOver(IncomingShareId('b'));
      expect(env.state.draft?.id, IncomingShareId('b'));
      expect(env.state.pending, isNull);
    });
  });

  group('draft', () {
    setUp(() async {
      env.receiver.entries = [env.raw('a')];
      await env.shares.sync();
      await env.shares.handOver(IncomingShareId('a'));
    });

    test('is removed after saving', () async {
      await env.shares.complete(IncomingShareId('a'));
      expect(env.state.draft, isNull);
      expect(env.store.state.draft, isNull);
      expect(env.shown, isNull);
    });

    test('is removed when discarded while held', () async {
      env.release('a');
      await env.shares.discard(IncomingShareId('a'));
      expect(env.state.draft, isNull);
    });

    test('stays when the process ends', () {
      env.restart();
      expect(env.state.draft?.id, IncomingShareId('a'));
      expect(env.shown, isNull);
    });
  });

  test('keeps the share pending when hand over cannot be saved', () async {
    env.receiver.entries = [env.raw('a')];
    await env.shares.sync();
    env.store.fail = true;

    await env.shares.handOver(IncomingShareId('a'));

    expect(env.state.pending?.id, IncomingShareId('a'));
    expect(env.state.draft, isNull);

    env.store.fail = false;
    await env.shares.complete(IncomingShareId('a'));
    expect(env.state.pending, isNull);
  });

  group('expiry', () {
    for (final (age, kept) in [
      (const Duration(hours: 23, minutes: 59), true),
      (const Duration(hours: 24), true),
      (const Duration(hours: 24, milliseconds: 1), false),
    ]) {
      test('after $age keeps: $kept', () async {
        env.receiver.entries = [env.raw('draft')];
        await env.shares.sync();
        await env.shares.handOver(IncomingShareId('draft'));
        env.receiver.entries = [env.raw('pending')];
        await env.shares.sync();

        env.now = env.now.add(age);
        final state = await env.shares.refresh();

        expect(state.pending != null, kept);
        expect(state.draft != null, kept);
        expect(state.handled.isNotEmpty, kept);
        expect(env.store.state, state);
      });
    }

    test('is not extended by a clock ahead of the device', () async {
      env.receiver.entries = [env.raw('a', ago: const Duration(days: -3))];
      await env.shares.sync();
      expect(env.state.pending?.receivedAt, env.now);

      env.now = env.now.add(const Duration(hours: 25));
      expect((await env.shares.refresh()).pending, isNull);
    });

    test('is applied when the state is read', () async {
      env.receiver.entries = [env.raw('a')];
      await env.shares.sync();
      env.now = env.now.add(const Duration(hours: 25));
      env.restart();

      expect(env.state.pending, isNull);
    });
  });

  test('clears the state and the native entries', () async {
    env.receiver.entries = [env.raw('a')];
    await env.shares.sync();
    await env.shares.handOver(IncomingShareId('a'));
    env.receiver.entries = [env.raw('b')];
    await env.shares.sync();

    await env.shares.clearAll();

    expect(env.state, const IncomingShareState());
    expect(env.store.state, const IncomingShareState());
    expect(env.receiver.cleared, 1);
    expect(env.shown, isNull);
  });

  test('does not restore the state saved while clearing', () async {
    env.receiver.entries = [env.raw('a')];
    await env.shares.sync();
    env.store.gate = Completer();
    final discard = env.shares.discard(IncomingShareId('other'));
    await Future<void>.delayed(Duration.zero);
    final clear = env.shares.clearAll();
    env.store.gate!.complete();
    await Future.wait([discard, clear]);

    expect(env.state, const IncomingShareState());
    expect(env.store.state, const IncomingShareState());
  });

  test('drops a fetch that started before clearing', () async {
    env.receiver
      ..entries = [env.raw('a')]
      ..gate = Completer();
    final sync = env.shares.sync();
    await Future<void>.delayed(Duration.zero);

    await env.shares.clearAll();
    env.receiver.gate!.complete();

    expect(await sync, isEmpty);
    expect(env.state, const IncomingShareState());
  });
}

class _Env {
  _Env() {
    restart();
  }

  final receiver = _FakeReceiver();
  final store = _FakeStore();
  DateTime now = DateTime(2026, 12, 23, 12);
  late ProviderContainer container;

  void restart() {
    container = ProviderContainer(
      overrides: [
        incomingShareReceiverProvider.overrideWithValue(receiver),
        pendingIncomingShareStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
  }

  IncomingShares get shares => container.read(incomingSharesProvider.notifier);
  IncomingShareState get state => container.read(incomingSharesProvider);
  IncomingShareId? get shown => container.read(shownIncomingShareProvider);

  void release(String id) => container
      .read(shownIncomingShareProvider.notifier)
      .release(IncomingShareId(id));

  RawIncomingShare raw(
    String id, {
    String? text,
    Duration ago = Duration.zero,
  }) => RawIncomingShare(
    v: 1,
    kind: 'text',
    id: IncomingShareId(id),
    receivedAt: now.subtract(ago),
    source: IncomingShareSource.androidSend,
    text: text ?? 'https://example.com/$id',
  );
}

class _FakeReceiver implements IncomingShareReceiver {
  List<RawIncomingShare> entries = [];
  final acked = <String>[];
  int cleared = 0;
  bool failAck = false;
  bool failFetch = false;
  Completer<void>? gate;

  @override
  Stream<void> get arrivals => const Stream.empty();

  @override
  Future<List<RawIncomingShare>> fetchPending() async {
    if (failFetch) {
      throw StateError('fetch');
    }
    final result = [...entries];
    await gate?.future;
    return result;
  }

  @override
  Future<void> ack(IncomingShareId id) async {
    if (failAck) {
      throw StateError('ack');
    }
    acked.add(id.value);
    entries = entries.where((e) => e.id != id).toList();
  }

  @override
  Future<void> clear() async {
    cleared++;
    entries = [];
  }
}

class _FakeStore implements PendingIncomingShareStore {
  IncomingShareState state = const IncomingShareState();
  bool fail = false;
  Completer<void>? gate;

  @override
  IncomingShareState read() => state;

  @override
  Future<void> write(IncomingShareState value) async {
    if (fail) {
      throw StateError('write');
    }
    state = value;
    await gate?.future;
  }
}
