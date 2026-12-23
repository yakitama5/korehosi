import 'package:flutter_app/app/routes/src/incoming_share_step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  IncomingShareStep decide({
    bool ready = true,
    bool invitePending = false,
    String? route = '/items',
    bool formShown = false,
    bool hasPending = true,
    bool resumeDue = false,
  }) => decideShareStep(
    ready: ready,
    invitePending: invitePending,
    route: route,
    formShown: formShown,
    hasPending: hasPending,
    resumeDue: resumeDue,
  );

  test('waits for authentication, registration and invites', () {
    expect(decide(ready: false), IncomingShareStep.wait);
    expect(decide(invitePending: true), IncomingShareStep.wait);
    for (final route in [
      null,
      '/',
      '/start',
      '/start/account_link',
      '/onboard_form',
      '/share_link/:shareLinkId',
      '/preview',
      '/settings/theme_mode',
    ]) {
      expect(decide(route: route), IncomingShareStep.wait, reason: '$route');
    }
  });

  test('opens on the screens without input', () {
    for (final route in [
      '/items',
      '/items/item/:itemId',
      '/analyze',
      '/analyze/analyze_detail',
      '/settings',
      '/settings/groups',
      '/settings/groups/group/:groupId',
    ]) {
      expect(decide(route: route), IncomingShareStep.openPending);
    }
  });

  test('does not interrupt input', () {
    for (final route in [
      '/items/edit',
      '/items/item/:itemId/edit',
      '/items/item/:itemId/purchase',
      '/settings/profile',
    ]) {
      expect(decide(route: route), IncomingShareStep.notifyEditing);
      expect(
        decide(route: route, hasPending: false, resumeDue: true),
        IncomingShareStep.wait,
      );
    }
    expect(decide(formShown: true), IncomingShareStep.notifyEditing);
  });

  test('asks about a held draft only when due', () {
    expect(
      decide(hasPending: false, resumeDue: true),
      IncomingShareStep.askResume,
    );
    expect(decide(hasPending: false), IncomingShareStep.wait);
    expect(decide(resumeDue: true), IncomingShareStep.openPending);
  });
}
