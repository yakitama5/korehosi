import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';

void main() {
  void backToForeground(WidgetTester tester) {
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
  }

  testWidgets('observes once and stops when the screen is closed', (
    tester,
  ) async {
    final observed = <AppLifecycleListener>[];
    final disposed = <Object>[];
    void onAllocation(ObjectEvent event) {
      if (event.object is AppLifecycleListener) {
        if (event is ObjectCreated) {
          observed.add(event.object as AppLifecycleListener);
        } else if (event is ObjectDisposed) {
          disposed.add(event.object);
        }
      }
    }

    FlutterMemoryAllocations.instance.addListener(onAllocation);
    addTearDown(
      () => FlutterMemoryAllocations.instance.removeListener(onAllocation),
    );

    final states = <AppLifecycleState>[];
    Widget build() => AppLifecycleBuilder(
      builder: (_, state) {
        states.add(state);
        return const SizedBox.shrink();
      },
    );
    await tester.pumpWidget(build());
    await tester.pumpWidget(build());
    backToForeground(tester);
    await tester.pump();

    expect(states.last, AppLifecycleState.resumed);
    expect(observed, hasLength(1));
    expect(disposed, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    backToForeground(tester);

    expect(disposed, observed);
    expect(tester.takeException(), isNull);
  });
}
