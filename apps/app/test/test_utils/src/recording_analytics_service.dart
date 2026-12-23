import 'package:packages_domain/common.dart';

/// 送られた内容を記録する
class RecordingAnalyticsService implements AnalyticsService {
  RecordingAnalyticsService({this.failure});

  /// 指定した場合は、記録した後に失敗する
  final Future<void> Function()? failure;

  final events = <AnalyticsEvent>[];
  final screens = <AnalyticsScreen>[];

  List<String> get log => [
    for (final event in events) '${event.name} ${event.parameters}',
  ];

  Future<void> _done() => failure?.call() ?? Future.value();

  @override
  Future<void> logEvent(AnalyticsEvent event) {
    events.add(event);
    return _done();
  }

  @override
  Future<void> screenView(AnalyticsScreen screen) {
    screens.add(screen);
    return _done();
  }

  @override
  Future<void> signedIn() => _done();

  @override
  Future<void> signedUp() => _done();
}
