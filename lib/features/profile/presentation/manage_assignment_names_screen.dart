import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/staff_session.dart';
import '../../../models/cashier.dart';
import '../../../models/consolidator.dart';
import '../../../models/firestore_enums.dart';
import '../../requisitions/requisition_providers.dart';

class ManageAssignmentNamesScreen extends ConsumerWidget {
  const ManageAssignmentNamesScreen({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    required bool cashier,
    String? id,
    String? initialName,
    bool active = true,
  }) async {
    final repository = ref.read(suppliersProvider);
    await showDialog<void>(
      context: context,
      builder: (_) => AssignmentNameDialog(
        cashier: cashier,
        id: id,
        initialName: initialName,
        active: active,
        onSave: (name, selectedActive) async {
          if (cashier) {
            final reference = repository.cashiers.doc(id);
            await reference.set(
              Cashier(id: reference.id, name: name, isActive: selectedActive),
            );
          } else {
            final reference = repository.consolidators.doc(id);
            final current = id == null ? null : await reference.get();
            await reference.set(
              Consolidator(
                id: reference.id,
                name: name,
                phone: current?.data()?.phone,
                isActive: selectedActive,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffProvider).value;
    if (staff?.role != UserRole.admin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage assignment names')),
        body: const Center(child: Text('Administrator access required')),
      );
    }
    final repository = ref.watch(suppliersProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage assignment names'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Consolidators'),
              Tab(text: 'Cashiers'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<List<Consolidator>>(
              stream: repository.watchConsolidators(),
              builder: (context, snapshot) => _list(
                context,
                ref,
                cashier: false,
                loading: !snapshot.hasData && !snapshot.hasError,
                error: snapshot.hasError,
                entries: [
                  for (final entry in snapshot.data ?? <Consolidator>[])
                    (id: entry.id, name: entry.name, active: entry.isActive),
                ],
              ),
            ),
            StreamBuilder<List<Cashier>>(
              stream: repository.watchCashiers(),
              builder: (context, snapshot) => _list(
                context,
                ref,
                cashier: true,
                loading: !snapshot.hasData && !snapshot.hasError,
                error: snapshot.hasError,
                entries: [
                  for (final entry in snapshot.data ?? <Cashier>[])
                    (id: entry.id, name: entry.name, active: entry.isActive),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref, {
    required bool cashier,
    required bool loading,
    required bool error,
    required List<({String id, String name, bool active})> entries,
  }) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error) return const Center(child: Text('Could not load names.'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () => _edit(context, ref, cashier: cashier),
          icon: const Icon(Icons.add),
          label: Text('Add ${cashier ? 'cashier' : 'consolidator'}'),
        ),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No ${cashier ? 'cashiers' : 'consolidators'} yet.'),
          ),
        for (final entry in entries)
          ListTile(
            title: Text(entry.name),
            subtitle: Text(entry.active ? 'Active' : 'Inactive'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _edit(
              context,
              ref,
              cashier: cashier,
              id: entry.id,
              initialName: entry.name,
              active: entry.active,
            ),
          ),
      ],
    );
  }
}

class AssignmentNameDialog extends StatefulWidget {
  const AssignmentNameDialog({
    super.key,
    required this.cashier,
    required this.id,
    required this.initialName,
    required this.active,
    required this.onSave,
  });
  final bool cashier;
  final String? id;
  final String? initialName;
  final bool active;
  final Future<void> Function(String name, bool active) onSave;

  @override
  State<AssignmentNameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<AssignmentNameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initialName,
  );
  late bool selectedActive = widget.active;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final name = controller.text.trim();
    if (name.isEmpty) {
      setState(() => error = 'Enter a name.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.onSave(name, selectedActive);
      if (mounted) Navigator.of(context).pop();
    } catch (exception) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Could not save: $exception';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      '${widget.id == null ? 'Add' : 'Edit'} ${widget.cashier ? 'cashier' : 'consolidator'}',
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: controller,
          autofocus: true,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        SwitchListTile(
          title: const Text('Active'),
          value: selectedActive,
          onChanged: saving
              ? null
              : (value) => setState(() => selectedActive = value),
        ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(saving ? 'Saving…' : 'Save'),
      ),
    ],
  );
}
