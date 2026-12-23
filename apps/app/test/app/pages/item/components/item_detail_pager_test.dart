import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_detail_pager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('moves to adjacent item with a horizontal swipe', (tester) async {
    final names = ['first', 'second', 'third'];

    await tester.pumpWidget(
      MaterialApp(
        home: ItemDetailPager(
          itemCount: names.length,
          initialIndex: 1,
          itemBuilder: (_, index) => Scaffold(body: Text(names[index])),
        ),
      ),
    );

    expect(find.text('second'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(find.text('third'), findsOneWidget);
  });
}
