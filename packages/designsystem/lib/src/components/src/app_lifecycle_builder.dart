import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:packages_core/util.dart';

class AppLifecycleBuilder extends HookWidget {
  const AppLifecycleBuilder({super.key, this.builder});

  final Widget Function(BuildContext context, AppLifecycleState state)? builder;

  @override
  Widget build(BuildContext context) {
    final appLifecycle = useState(AppLifecycleState.detached);
    useEffect(() {
      final listener = AppLifecycleListener(
        onStateChange: (state) {
          logger.d(state.name);
          appLifecycle.value = state;
        },
      );
      return listener.dispose;
    }, const []);

    if (builder == null) {
      return const SizedBox.shrink();
    }

    return builder!(context, appLifecycle.value);
  }
}
