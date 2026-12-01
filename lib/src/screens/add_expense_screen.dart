import 'package:material_ui/material_ui.dart';

import '../data/khata_store.dart';
import '../ledger.dart';
import '../models/group.dart';
import '../money.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key, required this.store, required this.group});

  final KhataStore store;
  final Group group;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  late final Map<String, TextEditingController> _shareFields = {
    for (final m in widget.group.members) m.id: TextEditingController(),
  };
  late String _paidBy = widget.group.members.first.id;
  late final Set<String> _included = {for (final m in widget.group.members) m.id};
  SplitType _split = SplitType.equal;
  String? _error;

  List<Member> get _members => widget.group.members;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    for (final c in _shareFields.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _amountPaisa {
    final value = parseAmount(_amount.text);
    return (value == null || value == 0) ? null : value;
  }

  /// Live hint under the split section.
  String _summary() {
    final amount = _amountPaisa;
    switch (_split) {
      case SplitType.equal:
        if (_included.isEmpty) return 'Pick who shares this expense.';
        if (amount == null) return 'Split between ${_included.length}.';
        final ids = [for (final m in _members) if (_included.contains(m.id)) m.id];
        final parts = splitEqually(amount, ids);
        final low = parts.values.reduce((a, b) => a < b ? a : b);
        final high = parts.values.reduce((a, b) => a > b ? a : b);
        return low == high
            ? '${formatPkr(low)} each'
            : '${formatPkr(high)} or ${formatPkr(low)} each, so it adds up exactly';
      case SplitType.exact:
        final assigned = _sumFields(parseAmount);
        if (amount == null) return '${formatPkr(assigned)} assigned';
        final left = amount - assigned;
        if (left == 0) return 'All ${formatPkr(amount)} assigned';
        return left > 0 ? '${formatPkr(left)} left to assign' : '${formatPkr(-left)} too much';
      case SplitType.percent:
        final assigned = _sumFields(parsePercent);
        final left = 10000 - assigned;
        if (left == 0) return '100% assigned';
        return left > 0 ? '${_percentText(left)} left to assign' : '${_percentText(-left)} too much';
    }
  }

  int _sumFields(int? Function(String) parse) {
    var sum = 0;
    for (final c in _shareFields.values) {
      sum += parse(c.text) ?? 0;
    }
    return sum;
  }

  String _percentText(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final frac = basisPoints % 100;
    return frac == 0 ? '$whole%' : '$whole.${frac.toString().padLeft(2, '0')}%';
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final amount = _amountPaisa!;

    final shares = <String, int>{};
    if (_split == SplitType.equal) {
      for (final m in _members) {
        if (_included.contains(m.id)) shares[m.id] = 1;
      }
    } else {
      for (final m in _members) {
        final text = _shareFields[m.id]!.text.trim();
        if (text.isEmpty) continue;
        final value = _split == SplitType.exact ? parseAmount(text) : parsePercent(text);
        if (value == null) {
          setState(() => _error = 'Check the value entered for ${m.name}.');
          return;
        }
        if (value > 0) shares[m.id] = value;
      }
    }

    final expense = Expense(
      id: newId(),
      title: _title.text.trim(),
      amount: amount,
      paidBy: _paidBy,
      splitType: _split,
      shares: shares,
      date: DateTime.now(),
    );
    try {
      await widget.store.addExpense(widget.group, expense);
    } on SplitException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add expense'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What was it for?', hintText: 'Groceries'),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a description' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount', prefixText: 'Rs '),
              validator: (value) => _amountPaisa == null ? 'Enter an amount like 1250 or 1250.50' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            Text('Paid by', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            DropdownMenu<String>(
              initialSelection: _paidBy,
              dropdownMenuEntries: [
                for (final m in _members) DropdownMenuEntry(value: m.id, label: m.name),
              ],
              onSelected: (value) {
                if (value != null) setState(() => _paidBy = value);
              },
            ),
            const SizedBox(height: 20),
            Text('Split', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<SplitType>(
              segments: const [
                ButtonSegment(value: SplitType.equal, label: Text('Equally')),
                ButtonSegment(value: SplitType.exact, label: Text('Amounts')),
                ButtonSegment(value: SplitType.percent, label: Text('Percent')),
              ],
              selected: {_split},
              onSelectionChanged: (selection) => setState(() {
                _split = selection.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 8),
            if (_split == SplitType.equal)
              for (final m in _members)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _included.contains(m.id),
                  title: Text(m.name),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _included.add(m.id);
                    } else {
                      _included.remove(m.id);
                    }
                  }),
                )
            else
              for (final m in _members)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(m.name, style: theme.textTheme.bodyLarge)),
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _shareFields[m.id],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.end,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: '0',
                            prefixText: _split == SplitType.exact ? 'Rs ' : null,
                            suffixText: _split == SplitType.percent ? '%' : null,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            Text(_summary(), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save expense')),
          ],
        ),
      ),
    );
  }
}
