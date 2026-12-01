import 'package:material_ui/material_ui.dart';

import '../data/khata_store.dart';
import '../models/group.dart';

class MembersSheet extends StatefulWidget {
  const MembersSheet({super.key, required this.store, required this.groupId});

  final KhataStore store;
  final String groupId;

  @override
  State<MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends State<MembersSheet> {
  final _controller = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add(Group group) async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _message = 'Type a name first.');
      return;
    }
    if (group.members.any((m) => m.name.toLowerCase() == name.toLowerCase())) {
      setState(() => _message = '$name is already in this group.');
      return;
    }
    await widget.store.addMember(group, name);
    _controller.clear();
    if (mounted) setState(() => _message = null);
  }

  Future<void> _remove(Group group, Member member) async {
    final removed = await widget.store.removeMember(group, member);
    if (!mounted) return;
    setState(() {
      _message = removed ? null : '${member.name} is part of an expense or payment, so they cannot be removed.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, child) {
        final group = widget.store.groupById(widget.groupId);
        if (group == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text('Members', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final m in group.members)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                        leading: CircleAvatar(child: Text(m.name.characters.first.toUpperCase())),
                        title: Text(m.name),
                        trailing: IconButton(
                          tooltip: 'Remove ${m.name}',
                          icon: const Icon(Icons.person_remove_outlined),
                          onPressed: () => _remove(group, m),
                        ),
                      ),
                  ],
                ),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Text(_message!, style: TextStyle(color: theme.colorScheme.error)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Add a member'),
                        onSubmitted: (_) => _add(group),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(onPressed: () => _add(group), child: const Text('Add')),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
