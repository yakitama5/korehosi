import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:test/test.dart';

void main() {
  Purchase purchase({
    DateTime? planDate,
    DateTime? sentAt,
    required bool surprise,
  }) => Purchase(
    id: PurchaseId('item'),
    planDate: planDate,
    sentAt: sentAt,
    surprise: surprise,
    uid: 'uid',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  final date = DateTime(2026, 12, 24);
  const none = PurchaseStatus.notPurchased;
  const plan = PurchaseStatus.purchasePlan;
  const done = PurchaseStatus.purchased;

  final cases = <(String, Purchase?, PurchaseStatus, PurchaseStatus)>[
    ('no purchase', null, none, none),
    ('no date', purchase(surprise: false), plan, plan),
    ('no date surprise', purchase(surprise: true), plan, none),
    ('planDate', purchase(planDate: date, surprise: false), plan, plan),
    ('planDate surprise', purchase(planDate: date, surprise: true), plan, none),
    ('sentAt', purchase(sentAt: date, surprise: false), done, done),
    ('sentAt surprise', purchase(sentAt: date, surprise: true), done, done),
    (
      'both dates',
      purchase(planDate: date, sentAt: date, surprise: true),
      done,
      done,
    ),
  ];

  for (final (name, value, adult, child) in cases) {
    test('derives the status: $name', () {
      expect(value.status(AgeGroup.adult), adult);
      expect(value.status(AgeGroup.child), child);
    });
  }
}
