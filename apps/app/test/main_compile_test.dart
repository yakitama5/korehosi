import 'package:flutter_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';

/// ほかのテストは`main.dart`を読み込まないため、起動部分だけで使う依存が
/// コンパイルできなくても全部成功してしまう。それを検出する。
void main() {
  test('the application entry point compiles', () {
    expect(app.main, isA<Function>());
  });
}
