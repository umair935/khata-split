import 'package:flutter_test/flutter_test.dart';
import 'package:khata_split/src/data/khata_store.dart';
import 'package:khata_split/src/ledger.dart';
import 'package:khata_split/src/models/group.dart';

void main() {
  test('data survives a restart', () async {
    final storage = MemoryStorage();
    final store = KhataStore(storage);
    await store.load();
    final g = await store.addGroup('Murree trip', ['Ali', 'Sara']);
    final ali = g.members[0].id;
    final sara = g.members[1].id;
    await store.addExpense(
      g,
      Expense(id: newId(), title: 'Hotel', amount: 800000, paidBy: ali, splitType: SplitType.equal,
          shares: {ali: 1, sara: 1}, date: DateTime(2026, 12, 1)),
    );
    await store.recordSettlement(g, Transfer(from: sara, to: ali, amount: 100000));

    final reopened = KhataStore(storage);
    await reopened.load();
    final again = reopened.groups.single;
    expect(again.name, 'Murree trip');
    expect(again.expenses.single.title, 'Hotel');
    expect(balancesFor(again), {ali: 300000, sara: -300000});
  });

  test('invalid splits are not saved', () async {
    final store = KhataStore(MemoryStorage());
    await store.load();
    final g = await store.addGroup('Flat', ['A', 'B']);
    final bad = Expense(id: newId(), title: 'Rent', amount: 1000, paidBy: g.members[0].id,
        splitType: SplitType.exact, shares: {g.members[0].id: 100}, date: DateTime(2026));
    await expectLater(store.addExpense(g, bad), throwsA(isA<SplitException>()));
    expect(g.expenses, isEmpty);
  });

  test('members used in an expense cannot be removed', () async {
    final store = KhataStore(MemoryStorage());
    await store.load();
    final g = await store.addGroup('Flat', ['A', 'B', 'C']);
    final a = g.members[0];
    final c = g.members[2];
    await store.addExpense(g, Expense(id: newId(), title: 'Milk', amount: 300, paidBy: a.id,
        splitType: SplitType.equal, shares: {a.id: 1, g.members[1].id: 1}, date: DateTime(2026)));
    expect(await store.removeMember(g, a), isFalse);
    expect(await store.removeMember(g, c), isTrue);
    expect(g.members.length, 2);
  });

  test('corrupt saved data starts empty with a message', () async {
    final store = KhataStore(MemoryStorage('{not json'));
    await store.load();
    expect(store.groups, isEmpty);
    expect(store.loadError, isNotNull);
  });
}
