import 'models/group.dart';

/// A suggested payment that moves balances toward zero.
class Transfer {
  const Transfer({required this.from, required this.to, required this.amount});

  final String from;
  final String to;
  final int amount;

  @override
  bool operator ==(Object other) =>
      other is Transfer && other.from == from && other.to == to && other.amount == amount;

  @override
  int get hashCode => Object.hash(from, to, amount);

  @override
  String toString() => 'Transfer($from -> $to: $amount)';
}

class SplitException implements Exception {
  const SplitException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// How much each participant owes for [expense], in paisa.
/// The values always add up to exactly `expense.amount`.
Map<String, int> splitExpense(Expense expense) {
  final ids = expense.shares.keys.toList();
  if (ids.isEmpty) throw const SplitException('Choose at least one person to split with.');
  if (expense.amount <= 0) throw const SplitException('Amount must be more than zero.');

  switch (expense.splitType) {
    case SplitType.equal:
      return splitEqually(expense.amount, ids);
    case SplitType.exact:
      final total = expense.shares.values.fold(0, (a, b) => a + b);
      if (total != expense.amount) {
        throw SplitException('Exact amounts add up to $total paisa, not ${expense.amount}.');
      }
      if (expense.shares.values.any((v) => v < 0)) {
        throw const SplitException('Amounts cannot be negative.');
      }
      return Map.of(expense.shares);
    case SplitType.percent:
      return splitByBasisPoints(expense.amount, expense.shares);
  }
}

/// Splits [amount] equally. Leftover paisa go one each to the first people,
/// so 10.00 between three is 3.34, 3.33, 3.33.
Map<String, int> splitEqually(int amount, List<String> ids) {
  final base = amount ~/ ids.length;
  final remainder = amount - base * ids.length;
  return {
    for (var i = 0; i < ids.length; i++) ids[i]: base + (i < remainder ? 1 : 0),
  };
}

/// Splits [amount] by percentages given in basis points (100% = 10000),
/// using the largest-remainder method so the parts add up exactly.
Map<String, int> splitByBasisPoints(int amount, Map<String, int> basisPoints) {
  final total = basisPoints.values.fold(0, (a, b) => a + b);
  if (total != 10000) {
    throw SplitException('Percentages add up to ${total / 100}%, not 100%.');
  }
  if (basisPoints.values.any((v) => v < 0)) {
    throw const SplitException('Percentages cannot be negative.');
  }
  final ids = basisPoints.keys.toList();
  final result = <String, int>{};
  final remainders = <String, int>{};
  var assigned = 0;
  for (final id in ids) {
    final raw = amount * basisPoints[id]!;
    result[id] = raw ~/ 10000;
    remainders[id] = raw % 10000;
    assigned += result[id]!;
  }
  final order = List.of(ids)
    ..sort((a, b) {
      final byRemainder = remainders[b]!.compareTo(remainders[a]!);
      return byRemainder != 0 ? byRemainder : ids.indexOf(a).compareTo(ids.indexOf(b));
    });
  for (var i = 0; i < amount - assigned; i++) {
    result[order[i]] = result[order[i]]! + 1;
  }
  return result;
}

/// Net balance per member in paisa. Positive means the group owes them,
/// negative means they owe the group. The values always sum to zero.
Map<String, int> balancesFor(Group group) {
  final net = {for (final m in group.members) m.id: 0};
  for (final e in group.expenses) {
    net[e.paidBy] = (net[e.paidBy] ?? 0) + e.amount;
    splitExpense(e).forEach((id, owed) => net[id] = (net[id] ?? 0) - owed);
  }
  for (final s in group.settlements) {
    net[s.from] = (net[s.from] ?? 0) + s.amount;
    net[s.to] = (net[s.to] ?? 0) - s.amount;
  }
  return net;
}

/// Suggests at most n - 1 payments that settle everyone, by repeatedly
/// matching the biggest debtor with the biggest creditor.
List<Transfer> settleUp(Map<String, int> balances) {
  final creditors = [
    for (final e in balances.entries)
      if (e.value > 0) MapEntry(e.key, e.value),
  ]..sort((a, b) => b.value.compareTo(a.value));
  final debtors = [
    for (final e in balances.entries)
      if (e.value < 0) MapEntry(e.key, -e.value),
  ]..sort((a, b) => b.value.compareTo(a.value));

  final credit = [for (final c in creditors) c.value];
  final debt = [for (final d in debtors) d.value];
  final transfers = <Transfer>[];
  var i = 0;
  var j = 0;
  while (i < debtors.length && j < creditors.length) {
    final pay = debt[i] < credit[j] ? debt[i] : credit[j];
    transfers.add(Transfer(from: debtors[i].key, to: creditors[j].key, amount: pay));
    debt[i] -= pay;
    credit[j] -= pay;
    if (debt[i] == 0) i++;
    if (credit[j] == 0) j++;
  }
  return transfers;
}
