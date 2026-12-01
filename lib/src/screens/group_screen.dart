import 'package:material_ui/material_ui.dart';

import '../data/khata_store.dart';
import '../ledger.dart';
import '../models/group.dart';
import '../money.dart';
import '../widgets/dialogs.dart';
import 'add_expense_screen.dart';
import 'members_sheet.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.store, required this.groupId});

  final KhataStore store;
  final String groupId;

  Future<void> _addExpense(BuildContext context, Group group) async {
    if (group.members.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least two members before adding expenses.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => AddExpenseScreen(store: store, group: group)),
    );
  }

  Future<void> _onMenu(BuildContext context, Group group, String action) async {
    if (action == 'rename') {
      final name = await showTextInputDialog(
        context,
        title: 'Rename group',
        label: 'Group name',
        action: 'Rename',
        initialValue: group.name,
      );
      if (name != null) await store.renameGroup(group, name);
    } else if (action == 'delete') {
      final ok = await confirm(
        context,
        title: 'Delete ${group.name}?',
        message: 'All expenses and payments in this group will be deleted. This cannot be undone.',
        action: 'Delete group',
      );
      if (!ok || !context.mounted) return;
      Navigator.of(context).pop();
      await store.deleteGroup(group);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, child) {
        final group = store.groupById(groupId);
        if (group == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('This group no longer exists.')));
        }
        final balances = balancesFor(group);
        final transfers = settleUp(balances);
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              actions: [
                IconButton(
                  tooltip: 'Members',
                  icon: const Icon(Icons.people_outline),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (context) => MembersSheet(store: store, groupId: groupId),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) => _onMenu(context, group, value),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename group')),
                    PopupMenuItem(value: 'delete', child: Text('Delete group')),
                  ],
                ),
              ],
              bottom: const TabBar(
                tabs: [Tab(text: 'Expenses'), Tab(text: 'Balances'), Tab(text: 'Settle up')],
              ),
            ),
            body: TabBarView(
              children: [
                _ExpensesTab(store: store, group: group),
                _BalancesTab(group: group, balances: balances),
                _SettleTab(store: store, group: group, transfers: transfers),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _addExpense(context, group),
              icon: const Icon(Icons.add),
              label: const Text('Add expense'),
            ),
          ),
        );
      },
    );
  }
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({required this.store, required this.group});

  final KhataStore store;
  final Group group;

  String _splitLabel(Expense e) {
    final n = e.shares.length;
    return switch (e.splitType) {
      SplitType.equal => n == group.members.length ? 'split equally' : 'split equally between $n',
      SplitType.exact => 'split by amount',
      SplitType.percent => 'split by percent',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (group.expenses.isEmpty) {
      return const _EmptyTab(
        icon: Icons.shopping_bag_outlined,
        title: 'No expenses yet',
        message: 'Tap Add expense to record who paid and who shares it.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: group.expenses.length,
      itemBuilder: (context, index) {
        final e = group.expenses[index];
        return Dismissible(
          key: ValueKey(e.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: theme.colorScheme.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
          ),
          onDismissed: (direction) async {
            final messenger = ScaffoldMessenger.of(context);
            await store.deleteExpense(group, e);
            messenger.showSnackBar(
              SnackBar(
                content: Text('Deleted ${e.title}'),
                action: SnackBarAction(label: 'Undo', onPressed: () => store.restoreExpense(group, e, index)),
              ),
            );
          },
          child: ListTile(
            title: Text(e.title),
            subtitle: Text('${group.nameOf(e.paidBy)} paid, ${_splitLabel(e)}\n${formatDate(e.date)}'),
            isThreeLine: true,
            trailing: Text(formatPkr(e.amount), style: theme.textTheme.titleMedium),
          ),
        );
      },
    );
  }
}

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({required this.group, required this.balances});

  final Group group;
  final Map<String, int> balances;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        ListTile(
          title: const Text('Total spent'),
          trailing: Text(formatPkr(group.totalSpent), style: theme.textTheme.titleMedium),
        ),
        const Divider(height: 1),
        for (final m in group.members)
          Builder(builder: (context) {
            final value = balances[m.id] ?? 0;
            final String label;
            final Color color;
            if (value > 0) {
              label = 'gets back ${formatPkr(value)}';
              color = theme.colorScheme.primary;
            } else if (value < 0) {
              label = 'owes ${formatPkr(-value)}';
              color = theme.colorScheme.error;
            } else {
              label = 'settled up';
              color = theme.colorScheme.onSurfaceVariant;
            }
            return ListTile(
              leading: CircleAvatar(child: Text(m.name.characters.first.toUpperCase())),
              title: Text(m.name),
              trailing: Text(label, style: theme.textTheme.bodyLarge?.copyWith(color: color)),
            );
          }),
      ],
    );
  }
}

class _SettleTab extends StatelessWidget {
  const _SettleTab({required this.store, required this.group, required this.transfers});

  final KhataStore store;
  final Group group;
  final List<Transfer> transfers;

  Future<void> _markPaid(BuildContext context, Transfer t) async {
    final ok = await confirm(
      context,
      title: 'Record payment?',
      message: '${group.nameOf(t.from)} paid ${group.nameOf(t.to)} ${formatPkr(t.amount)}.',
      action: 'Record payment',
    );
    if (ok) await store.recordSettlement(group, t);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = group.settlements.reversed.toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (transfers.isEmpty)
          const _EmptyTab(
            icon: Icons.check_circle_outline,
            title: 'Everyone is settled up',
            message: 'New expenses will show who needs to pay whom here.',
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'The fewest payments that settle the group',
              style: theme.textTheme.labelLarge,
            ),
          ),
          for (final t in transfers)
            ListTile(
              title: Text('${group.nameOf(t.from)} pays ${group.nameOf(t.to)}'),
              subtitle: Text(formatPkr(t.amount)),
              trailing: FilledButton.tonal(
                onPressed: () => _markPaid(context, t),
                child: const Text('Mark paid'),
              ),
            ),
        ],
        if (history.isNotEmpty) ...[
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Recorded payments', style: theme.textTheme.labelLarge),
          ),
          for (final s in history)
            ListTile(
              dense: true,
              title: Text('${group.nameOf(s.from)} paid ${group.nameOf(s.to)}'),
              subtitle: Text(formatDate(s.date)),
              trailing: Text(formatPkr(s.amount)),
            ),
        ],
      ],
    );
  }
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 64, 32, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
