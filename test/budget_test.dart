import 'package:account_new/models/budget.dart';
import 'package:account_new/utils/constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Budget.isActiveOn', () {
    test('keeps a monthly budget through the last day, then expires', () {
      const budget = Budget(
        periodType: BudgetPeriod.month,
        amountCents: 100000,
        startDate: '2026-04-01',
        endDate: '2026-04-30',
      );

      expect(budget.isActiveOn(DateTime(2026, 4, 30)), isTrue);
      expect(budget.isActiveOn(DateTime(2026, 5, 1)), isFalse);
    });

    test('keeps a yearly budget through December 31, then expires', () {
      const budget = Budget(
        periodType: BudgetPeriod.year,
        amountCents: 1200000,
        startDate: '2026-01-01',
        endDate: '2026-12-31',
      );

      expect(budget.isActiveOn(DateTime(2026, 12, 31)), isTrue);
      expect(budget.isActiveOn(DateTime(2027, 1, 1)), isFalse);
    });

    test('keeps a weekly budget through its last day, then expires', () {
      // 2026-04-06 is a Monday; the week runs Mon 06 -> Sun 12.
      const budget = Budget(
        periodType: BudgetPeriod.week,
        amountCents: 50000,
        startDate: '2026-04-06',
        endDate: '2026-04-12',
      );

      expect(budget.isActiveOn(DateTime(2026, 4, 6)), isTrue);
      expect(budget.isActiveOn(DateTime(2026, 4, 12)), isTrue);
      expect(budget.isActiveOn(DateTime(2026, 4, 13)), isFalse);
    });

    test('expired budgets fall on the archived side of the today boundary', () {
      const expired = Budget(
        periodType: BudgetPeriod.month,
        amountCents: 100000,
        startDate: '2026-03-01',
        endDate: '2026-03-31',
      );
      const active = Budget(
        periodType: BudgetPeriod.month,
        amountCents: 100000,
        startDate: '2026-04-01',
        endDate: '2026-04-30',
      );
      const today = '2026-04-15';

      // Same predicate the management screen uses to split the lists.
      expect(expired.endDate.compareTo(today) < 0, isTrue);
      expect(active.endDate.compareTo(today) >= 0, isTrue);
      expect(expired.isActiveOn(DateTime(2026, 4, 15)), isFalse);
      expect(active.isActiveOn(DateTime(2026, 4, 15)), isTrue);
    });
  });

  test('BudgetPeriod.all offers week, month, year and custom', () {
    expect(BudgetPeriod.all, containsAll(<String>[
      BudgetPeriod.week,
      BudgetPeriod.month,
      BudgetPeriod.year,
      BudgetPeriod.custom,
    ]));
  });
}
