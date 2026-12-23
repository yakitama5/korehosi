import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_domain/item.dart';

void main() {
  final priceCases = <(String, Purchase?, String?)>[
    ('no purchase', null, null),
    ('purchase without price', _purchase(), null),
    ('zero price', _purchase(price: 0), '¥0'),
    ('price', _purchase(price: 1000), '¥1000'),
  ];
  for (final (name, purchase, expected) in priceCases) {
    testWidgets('shows the price only when entered: $name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              height: 300,
              child: ItemsCard(item: _item(purchase: purchase)),
            ),
          ),
        ),
      );

      expect(
        find.textContaining('¥'),
        expected == null ? findsNothing : findsOne,
      );
      if (expected != null) {
        expect(find.text(expected), findsOne);
      }
    });
  }
}

Item _item({Purchase? purchase}) => Item(
  id: ItemId('item'),
  name: 'item name',
  wishRank: 1,
  purchase: purchase,
  purchaseStatus: PurchaseStatus.notPurchased,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Purchase _purchase({int? price}) => Purchase(
  id: PurchaseId('item'),
  price: price,
  surprise: false,
  uid: 'uid',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);
