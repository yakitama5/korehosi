import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_branch/src/core/service/branch_deep_link_service.dart';

void main() {
  group('parseBranchSessionLink', () {
    test('returns the canonical URL of a clicked link', () {
      expect(
        parseBranchSessionLink(<dynamic, dynamic>{
          '+clicked_branch_link': true,
          r'$canonical_url': 'https://example.com/share_link/abc',
        }),
        Uri.parse('https://example.com/share_link/abc'),
      );
    });

    test('ignores sessions without a clicked link or a URL', () {
      for (final data in <Map<dynamic, dynamic>>[
        {},
        {'+clicked_branch_link': false, r'$canonical_url': 'https://a.test'},
        {'+clicked_branch_link': true},
        {'+clicked_branch_link': true, r'$canonical_url': 1},
      ]) {
        expect(parseBranchSessionLink(data), isNull);
      }
    });
  });
}
