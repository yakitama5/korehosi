import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';

class _CountingScrollController extends ScrollController {
  final listeners = <VoidCallback>[];

  @override
  void addListener(VoidCallback listener) {
    listeners.add(listener);
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners.remove(listener);
    super.removeListener(listener);
  }
}

void main() {
  testWidgets('observes the scroll once and releases it', (tester) async {
    final controller = _CountingScrollController();
    addTearDown(controller.dispose);
    Widget build() => MaterialApp(
      home: AnimatedSwitcherFab(controller: controller, expandWidth: 200),
    );

    await tester.pumpWidget(build());
    await tester.pumpWidget(build());

    expect(controller.listeners, hasLength(1));

    await tester.pumpWidget(const SizedBox.shrink());

    expect(controller.listeners, isEmpty);
  });
}
