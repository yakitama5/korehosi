import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  group('resolvePendingLocation', () {
    final allowed = <String, String>{
      '/share_link/abc': '/share_link/abc',
      'https://example.com/share_link/A-b_9': '/share_link/A-b_9',
      // 外部のhostやqueryは使わず、内部のrouteだけになる
      'https://evil.example/share_link/abc?next=/settings#x': '/share_link/abc',
      '/share_link/${'a' * 128}': '/share_link/${'a' * 128}',
    };
    for (final MapEntry(:key, :value) in allowed.entries) {
      test('allows $key', () {
        expect(resolvePendingLocation(Uri.parse(key)), value);
      });
    }

    final rejected = [
      '/',
      '/items',
      '/settings/account',
      'https://evil.example/items',
      '/share_link',
      '/share_link/',
      '/share_link/a/b',
      '/share_link/a%2Fb',
      '/share_link/..',
      '/share_link/%2E%2E',
      '/share_link/a.b',
      '/share_link/%E3%81%82',
      '/share_link/${'a' * 129}',
    ];
    for (final input in rejected) {
      test('rejects $input', () {
        expect(resolvePendingLocation(Uri.parse(input)), isNull);
      });
    }
  });

  test('PendingRoute keeps the latest allowed link until cleared', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(pendingRouteProvider.notifier)
      ..hold(Uri.parse('/share_link/first'))
      ..hold(Uri.parse('/share_link/second'))
      ..hold(Uri.parse('/items'));

    expect(container.read(pendingRouteProvider), '/share_link/second');
    notifier.clear();
    expect(container.read(pendingRouteProvider), isNull);
  });
}
