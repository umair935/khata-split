import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khata_split/src/app.dart';
import 'package:khata_split/src/data/khata_store.dart';

void main() {
  testWidgets('create a group, add an expense and see who pays whom', (tester) async {
    final store = KhataStore(MemoryStorage());
    await store.load();
    await tester.pumpWidget(KhataApp(store: store));

    expect(find.text('No groups yet'), findsOneWidget);

    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Group name'), 'Flat 4B');
    await tester.enterText(find.widgetWithText(TextFormField, 'Members'), 'Ali, Sara');
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();

    expect(find.text('Flat 4B'), findsOneWidget);
    expect(find.text('No expenses yet'), findsOneWidget);

    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'What was it for?'), 'Groceries');
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '1000');
    await tester.pump();
    expect(find.text('Rs 500 each'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Rs 1,000'), findsOneWidget);

    await tester.tap(find.text('Settle up'));
    await tester.pumpAndSettle();
    expect(find.text('Sara pays Ali'), findsOneWidget);
    expect(find.text('Rs 500'), findsOneWidget);
  });

  testWidgets('a group needs at least two members', (tester) async {
    final store = KhataStore(MemoryStorage());
    await store.load();
    await tester.pumpWidget(KhataApp(store: store));
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Group name'), 'Solo');
    await tester.enterText(find.widgetWithText(TextFormField, 'Members'), 'Ali');
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();
    expect(find.text('Add at least two names'), findsOneWidget);
  });
}
