import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock_provider.g.dart';

typedef Clock = DateTime Function();

/// 現在時刻。テストで差し替える。
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => DateTime.now;
