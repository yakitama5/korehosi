import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/share.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod/riverpod.dart';

import '../test_utils/recording_analytics_service.dart';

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

  test('does not report a superseded image as having no URL', () async {
    env.receiver.entries = [env.raw('new')];
    await env.shares.sync();
    env.receiver.entries = [
      env.image('old').copyWith(
        receivedAt: env.now.subtract(const Duration(minutes: 1)),
      ),
    ];

    final receipts = await env.shares.sync();

    expect(receipts.single.outcome, IncomingShareOutcome.accepted);
    expect(env.state.pending?.id, IncomingShareId('new'));
  });

  group('analytics', () {
    String received(String result, {String launch = 'cold'}) =>
        'incoming_share_received '
        '{input_source: android_send, result: $result, launch: $launch}';
    String shown(String authPath) =>
        'share_draft_shown '
        '{input_source: android_send, auth_path: $authPath}';
    final id = IncomingShareId('a');

    test('counts each judged entry except expired ones', () async {
      env.receiver.entries = [
        env.raw('a'),
        env.raw('text', text: '欲しい物'),
        env.raw('bad', text: 'https://'),
        env.raw('expired', ago: const Duration(hours: 25)),
      ];
      await env.shares.sync();
      env.receiver.entries = [env.raw('b')];
      await env.shares.sync();

      expect(env.analytics.log, [
        received('accepted'),
        received('no_url'),
        received('invalid'),
        received('accepted', launch: 'warm'),
      ]);
    });

    test('counts an entry once across refetch and restart', () async {
      env.receiver
        ..entries = [env.raw('a')]
        ..failAck = true;
      await env.shares.sync();
      await env.shares.sync();
      env.restart();
      await env.shares.sync();

      expect(env.analytics.log, [received('accepted')]);
    });

    test('counts only after saving succeeds', () async {
      env.receiver.entries = [env.raw('a')];
      env.store.fail = true;
      await env.shares.sync();
      expect(env.analytics.log, isEmpty);

      env.store.fail = false;
      await env.shares.sync();
      expect(env.analytics.log, [received('accepted', launch: 'warm')]);
    });

    test('counts the draft once across re-shows and restart', () async {
      env.receiver.entries = [env.raw('a')];
      await env.shares.sync();
      env.analytics.events.clear();

      env.store.fail = true;
      await env.shares.handOver(id);
      expect(env.analytics.log, isEmpty);
      env.store.fail = false;
      await Future.wait([env.shares.handOver(id), env.shares.handOver(id)]);
      env.restart();
      await env.shares.handOver(id);

      expect(env.analytics.log, [shown('direct')]);
    });

    for (final (waited, expected) in [
      ([ShareAuthPath.afterGroupSelect], 'after_group_select'),
      (
        [ShareAuthPath.afterAuth, ShareAuthPath.afterGroupSelect],
        'after_auth',
      ),
      (
        [ShareAuthPath.afterGroupSelect, ShareAuthPath.afterAuth],
        'after_auth',
      ),
    ]) {
      test('tells the path: $waited', () async {
        env.receiver.entries = [env.raw('a')];
        await env.shares.sync();
        for (final path in waited) {
          env.shares.noteWaited(id, path);
        }
        await env.shares.handOver(id);

        expect(env.analytics.log.last, shown(expected));
      });
    }

    test('does not count a discarded share as shown', () async {
      env.receiver.entries = [env.raw('a')];
      await env.shares.sync();
      await env.shares.discard(id);
      await env.shares.handOver(id);

      expect(env.analytics.log, [received('accepted')]);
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

  group('image', () {
    test('accepts an image without a URL', () async {
      env.receiver.entries = [env.image('a')];

      final receipts = await env.shares.sync();

      expect(receipts.single.outcome, IncomingShareOutcome.accepted);
      expect(env.state.pending?.url, isNull);
      expect(env.state.pending?.image, _sharedImage);
      expect(env.images.folders, {IncomingShareId('a')});
      expect(env.receiver.acked, ['a']);
    });

    test('keeps the URL when the image is rejected', () async {
      env.images.failure = SharedImageFailure.unsupported;
      env.receiver.entries = [env.image('a', text: 'https://example.com')];

      final receipts = await env.shares.sync();

      expect(receipts.single.imageFailure, SharedImageFailure.unsupported);
      expect(env.state.pending?.url, Uri.parse('https://example.com'));
      expect(env.state.pending?.image, isNull);
    });

    test('reports a failure of the native side', () async {
      env.receiver.entries = [
        env.image('a', error: SharedImageFailure.tooLarge),
      ];

      final receipts = await env.shares.sync();

      expect(receipts.single.imageFailure, SharedImageFailure.tooLarge);
      expect(env.state.pending, isNull);
      expect(env.receiver.acked, ['a']);
    });

    test('removes files on replacement, completion and expiry', () async {
      env.receiver.entries = [env.image('a')];
      await env.shares.sync();
      env.receiver.entries = [env.image('b')];
      await env.shares.sync();
      expect(env.images.folders, {IncomingShareId('b')});

      await env.shares.handOver(IncomingShareId('b'));
      await env.shares.complete(IncomingShareId('b'));
      expect(env.images.folders, isEmpty);

      env.receiver.entries = [env.image('c')];
      await env.shares.sync();
      env.now = env.now.add(const Duration(hours: 25));
      await env.shares.refresh();
      expect(env.images.folders, isEmpty);
    });

    test('keeps the file of the shown form until it closes', () async {
      env.receiver.entries = [env.image('a')];
      await env.shares.sync();
      await env.shares.handOver(IncomingShareId('a'));

      env.now = env.now.add(const Duration(hours: 25));
      await env.shares.refresh();
      expect(env.images.folders, {IncomingShareId('a')});

      env.release('a');
      await env.shares.sync();
      expect(env.images.folders, isEmpty);
    });

    test('removes files on sign out and orphans on start', () async {
      env.receiver.entries = [env.image('a')];
      await env.shares.sync();
      await env.shares.clearAll();
      expect(env.images.folders, isEmpty);

      env.images.folders.add(IncomingShareId('orphan'));
      env.restart();
      await env.shares.sync();
      expect(env.images.folders, isEmpty);
    });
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
  final images = _FakeImages();
  final analytics = RecordingAnalyticsService();
  DateTime now = DateTime(2026, 12, 23, 12);
  late ProviderContainer container;

  void restart() {
    container = ProviderContainer(
      overrides: [
        incomingShareReceiverProvider.overrideWithValue(receiver),
        pendingIncomingShareStoreProvider.overrideWithValue(store),
        sharedImageStoreProvider.overrideWithValue(images),
        clockProvider.overrideWithValue(() => now),
        analyticsServiceProvider.overrideWithValue(analytics),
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

  RawIncomingShare image(
    String id, {
    String text = '',
    SharedImageFailure? error,
  }) => raw(id, text: text).copyWith(
    kind: imageShareKind,
    imagePath: error == null ? '/pending/$id' : null,
    imageError: error,
  );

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

const _sharedImage = SharedImage(fileName: 'image.png', mimeType: 'image/png');

class _FakeImages implements SharedImageStore {
  Set<IncomingShareId> folders = {};
  SharedImageFailure? failure;

  @override
  Future<SharedImageImport> import(
    IncomingShareId id,
    String sourcePath,
  ) async {
    final rejected = failure;
    if (rejected != null) {
      return SharedImageRejected(rejected);
    }
    folders.add(id);
    return const SharedImageImported(_sharedImage);
  }

  @override
  String? pathOf(IncomingShareId id, SharedImage image) => null;

  @override
  Future<void> retain(Set<IncomingShareId> ids) async =>
      folders = folders.intersection(ids);
}
