import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:khata_split/src/ledger.dart';
import 'package:khata_split/src/models/group.dart';

Expense expense(String paidBy, int amount, Map<String, int> shares, [SplitType type = SplitType.equal]) =>
    Expense(
      id: newId(),
      title: 'test',
      amount: amount,
      paidBy: paidBy,
      splitType: type,
      shares: shares,
      date: DateTime(2026, 12, 1),
    );

Group groupOf(List<String> ids) => Group(id: 'g', name: 'Flat', members: [for (final id in ids) Member(id: id, name: id)]);

void main() {
  group('splitting', () {
    test('equal split hands leftover paisa to the first people', () {
      expect(splitEqually(1000, ['a', 'b', 'c']), {'a': 334, 'b': 333, 'c': 333});
    });

    test('percent split always adds up to the amount', () {
      final parts = splitByBasisPoints(1001, {'a': 3333, 'b': 3333, 'c': 3334});
      expect(parts.values.reduce((x, y) => x + y), 1001);
      expect(parts, {'a': 334, 'b': 333, 'c': 334});
    });

    test('percent split rejects totals other than 100%', () {
      expect(() => splitByBasisPoints(1000, {'a': 5000, 'b': 4000}), throwsA(isA<SplitException>()));
    });

    test('exact split must match the amount', () {
      final e = expense('a', 1000, {'a': 400, 'b': 500}, SplitType.exact);
      expect(() => splitExpense(e), throwsA(isA<SplitException>()));
    });

    test('empty split is rejected', () {
      expect(() => splitExpense(expense('a', 1000, {})), throwsA(isA<SplitException>()));
    });
  });

  group('balances and settle up', () {
    test('three friends, mixed split types', () {
      final g = groupOf(['ali', 'sara', 'umair']);
      g.expenses.addAll([
        expense('ali', 300000, {'ali': 1, 'sara': 1, 'umair': 1}),
        expense('sara', 90000, {'sara': 1, 'umair': 1}),
        expense('umair', 150000, {'ali': 5000, 'sara': 2500, 'umair': 2500}, SplitType.percent),
      ]);
      final balances = balancesFor(g);
      expect(balances, {'ali': 125000, 'sara': -92500, 'umair': -32500});

      final transfers = settleUp(balances);
      expect(transfers, [
        const Transfer(from: 'sara', to: 'ali', amount: 92500),
        const Transfer(from: 'umair', to: 'ali', amount: 32500),
      ]);
    });

    test('recording the suggested payments settles everyone', () {
      final g = groupOf(['a', 'b', 'c', 'd']);
      g.expenses.add(expense('a', 10000, {'a': 1, 'b': 1, 'c': 1, 'd': 1}));
      g.expenses.add(expense('b', 3000, {'c': 1, 'd': 1}));
      for (final t in settleUp(balancesFor(g))) {
        g.settlements.add(Settlement(id: newId(), from: t.from, to: t.to, amount: t.amount, date: DateTime(2026)));
      }
      expect(balancesFor(g).values.every((v) => v == 0), isTrue);
    });

    test('random groups always balance with at most n - 1 payments', () {
      final rng = Random(42);
      for (var run = 0; run < 500; run++) {
        final size = 2 + rng.nextInt(5);
        final ids = [for (var i = 0; i < size; i++) 'm$i'];
        final g = groupOf(ids);
        final count = 1 + rng.nextInt(8);
        for (var k = 0; k < count; k++) {
          final people = (List.of(ids)..shuffle(rng)).take(1 + rng.nextInt(ids.length));
          g.expenses.add(expense(ids[rng.nextInt(ids.length)], 1 + rng.nextInt(1000000), {for (final p in people) p: 1}));
        }
        final balances = balancesFor(g);
        expect(balances.values.reduce((x, y) => x + y), 0);
        final transfers = settleUp(balances);
        expect(transfers.length, lessThanOrEqualTo(ids.length - 1));
        for (final t in transfers) {
          balances[t.from] = balances[t.from]! + t.amount;
          balances[t.to] = balances[t.to]! - t.amount;
        }
        expect(balances.values.every((v) => v == 0), isTrue);
      }
    });
  });
}
