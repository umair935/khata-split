import 'package:material_ui/material_ui.dart';

import '../data/khata_store.dart';
import '../money.dart';
import 'group_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key, required this.store});

  final KhataStore store;

  Future<void> _createGroup(BuildContext context) async {
    final result = await showDialog<(String, List<String>)>(
      context: context,
      builder: (context) => const NewGroupDialog(),
    );
    if (result == null) return;
    final group = await store.addGroup(result.$1, result.$2);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => GroupScreen(store: store, groupId: group.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, child) {
        final groups = store.groups;
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: const Text('Khata Split')),
          body: Column(
            children: [
              if (store.loadError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(store.loadError!, style: TextStyle(color: theme.colorScheme.error)),
                ),
              Expanded(
                child: groups.isEmpty
                    ? const _EmptyGroups()
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: groups.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          final count = group.members.length;
                          return ListTile(
                            leading: CircleAvatar(child: Text(group.name.characters.first.toUpperCase())),
                            title: Text(group.name),
                            subtitle: Text('$count ${count == 1 ? 'member' : 'members'}, '
                                '${formatPkr(group.totalSpent)} spent'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => GroupScreen(store: store, groupId: group.id),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _createGroup(context),
            icon: const Icon(Icons.group_add_outlined),
            label: const Text('New group'),
          ),
        );
      },
    );
  }
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('No groups yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Create a group for your flat, a trip or a dinner, then add who paid for what.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Returns the group name and member names, or null if cancelled.
class NewGroupDialog extends StatefulWidget {
  const NewGroupDialog({super.key});

  @override
  State<NewGroupDialog> createState() => _NewGroupDialogState();
}

class _NewGroupDialogState extends State<NewGroupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _members = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _members.dispose();
    super.dispose();
  }

  List<String> get _memberNames =>
      _members.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  String? _validateMembers(String? value) {
    final names = _memberNames;
    if (names.length < 2) return 'Add at least two names';
    final unique = names.map((n) => n.toLowerCase()).toSet();
    if (unique.length != names.length) return 'Each name must be different';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((_name.text.trim(), _memberNames));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New group'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Group name', hintText: 'Flat 4B'),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a group name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _members,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Members',
                hintText: 'Ali, Sara, Umair',
                helperText: 'Separate names with commas',
              ),
              validator: _validateMembers,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Create group')),
      ],
    );
  }
}
