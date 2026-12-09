import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_form_fields.dart';
import '../../../data/requisitions_repository.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/requisition_item.dart';
import '../requisition_providers.dart';
import '../requisition_values.dart';

class _FormLine {
  _FormLine({this.original, this.selected})
    : quantity = TextEditingController(
        text: original?.quantityRequested.toString(),
      ),
      price = TextEditingController(
        text: original == null
            ? null
            : decimalPesos(original.estimatedUnitPrice),
      );
  final RequisitionItem? original;
  String? selected;
  final TextEditingController quantity, price;
  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

class RequisitionFormScreen extends ConsumerStatefulWidget {
  const RequisitionFormScreen({super.key, this.original});
  final SavedRequisition? original;
  @override
  ConsumerState<RequisitionFormScreen> createState() => _FormState();
}

class _FormState extends ConsumerState<RequisitionFormScreen> {
  final form = GlobalKey<FormState>();
  late final notes = TextEditingController(text: widget.original?.header.notes);
  late RequisitionTriggerType? trigger = widget.original?.header.triggerType;
  late final lines = [
    for (final line in widget.original?.lines ?? <RequisitionItem>[])
      _FormLine(original: line, selected: line.itemId),
    if (widget.original == null) _FormLine(),
  ];
  bool busy = false;

  @override
  void dispose() {
    notes.dispose();
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  void prefill(List<InventoryItem> matches) {
    setState(() {
      for (final item in matches) {
        final blank = lines
            .where(
              (l) =>
                  l.selected == null &&
                  l.quantity.text.isEmpty &&
                  l.price.text.isEmpty,
            )
            .firstOrNull;
        if (blank == null) {
          lines.add(_FormLine(selected: item.id));
        } else {
          blank.selected = item.id;
        }
      }
    });
  }

  Future<void> save(Map<String, InventoryItem> catalog) async {
    if (busy || form.currentState?.validate() != true) return;
    if (lines.isEmpty) {
      appMessage('Add at least one item.');
      return;
    }
    setState(() => busy = true);
    try {
      final actor = ref.read(staffProvider).requireValue!;
      final repo = ref.read(requisitionsProvider);
      final original = widget.original;
      final items = [
        for (final line in lines)
          RequisitionItem(
            id: line.original?.id ?? repo.newLineId(),
            itemId: line.selected!,
            itemName: line.selected == line.original?.itemId
                ? line.original!.itemName
                : catalog[line.selected]!.name,
            quantityRequested: int.parse(line.quantity.text.trim()),
            estimatedUnitPrice: parseCentavos(line.price.text)!,
          ),
      ];
      final number =
          original?.header.requisitionNo ??
          await ref.read(numbersProvider).next();
      if (!mounted) return;
      final commit = original == null
          ? repo.createDraft(
              number: number,
              actor: actor,
              trigger: trigger!,
              notes: notes.text.trim(),
              lines: items,
            )
          : repo.editDraft(original, actor, trigger!, notes.text.trim(), items);
      unawaited(
        commit.catchError(
          (Object e) => appMessage(
            'Could not sync $number. Reopen the requisition before retrying. $e',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      appMessage('Could not save the draft. $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget lineCard(_FormLine line, Map<String, InventoryItem> catalog) {
    final item = catalog[line.selected];
    final unit = switch (item?.unit) {
      InventoryUnit.g => 'gram',
      InventoryUnit.pcs => 'piece',
      null => null,
    };
    final used = lines
        .where((other) => other != line)
        .map((other) => other.selected)
        .toSet();
    return Card(
      key: ObjectKey(line),
      child: Padding(
        padding: AppSpacing.inset,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              key: ValueKey(line.selected),
              initialValue: line.selected,
              decoration: const InputDecoration(labelText: 'Inventory item *'),
              isExpanded: true,
              validator: (v) => v == null ? 'Select an inventory item.' : null,
              items: [
                if (line.selected != null &&
                    item == null &&
                    line.original != null)
                  DropdownMenuItem(
                    value: line.selected,
                    child: Text(line.original!.itemName),
                  ),
                for (final i in catalog.values.where(
                  (i) => !used.contains(i.id),
                ))
                  DropdownMenuItem(
                    value: i.id,
                    child: Text(i.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() {
                if (line.selected == v) return;
                line.selected = v;
                line.quantity.clear();
                line.price.clear();
              }),
            ),
            AppSpacing.smallGap,
            AppFormField(
              label: unit == null ? 'Quantity' : 'Quantity (${unit}s)',
              readOnly: unit == null,
              requiredField: true,
              controller: line.quantity,
              keyboardType: TextInputType.number,
              validator: (value) {
                final text = value?.trim() ?? '';
                return !RegExp(r'^\d+$').hasMatch(text) ||
                        (int.tryParse(text) ?? 0) <= 0
                    ? 'Enter a positive whole quantity.'
                    : null;
              },
            ),
            AppSpacing.smallGap,
            AppFormField(
              label: unit == null
                  ? 'Estimated unit price'
                  : 'Estimated unit price (per $unit)',
              readOnly: unit == null,
              requiredField: true,
              prefix: '₱ ',
              controller: line.price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => parseCentavos(value ?? '') == null
                  ? 'Enter a peso amount with up to two decimals.'
                  : null,
            ),
            if (item == null && line.selected != null)
              const Text(
                'The inventory unit is unavailable. Reload inventory to change this quantity or price.',
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() {
                  lines.remove(line);
                  line.dispose();
                }),
                child: const Text('Remove item'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(staffProvider).value;
    if (actor?.role != UserRole.procurementOfficer) {
      return const Scaffold(
        body: AppAsyncState('A procurement officer is required.'),
      );
    }
    final inventory = ref.watch(catalogProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.original == null ? 'Create requisition' : 'Edit draft',
        ),
      ),
      body: SafeArea(
        child: inventory.when(
          loading: () =>
              const AppAsyncState('Loading inventory…', loading: true),
          error: (e, _) => AppAsyncState(
            'Could not load inventory. $e',
            retry: () => ref.invalidate(catalogProvider),
          ),
          data: (catalog) {
            final byId = {for (final item in catalog.items) item.id: item};
            final selected = lines.map((line) => line.selected).toSet();
            final lowStock = byId.values
                .where(
                  (item) =>
                      item.quantityOnHand <= item.reorderLevel &&
                      !selected.contains(item.id),
                )
                .toList();
            return AbsorbPointer(
              absorbing: busy,
              child: Form(
                key: form,
                child: SingleChildScrollView(
                  padding: AppSpacing.page,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<RequisitionTriggerType>(
                        initialValue: trigger,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Trigger type *',
                        ),
                        items: [
                          for (final t in RequisitionTriggerType.values)
                            DropdownMenuItem(
                              value: t,
                              child: Text(triggerLabel(t)),
                            ),
                        ],
                        validator: (v) =>
                            v == null ? 'Select a trigger type.' : null,
                        onChanged: (v) => setState(() => trigger = v),
                      ),
                      AppSpacing.gap,
                      AppFormField(
                        label: 'Notes',
                        controller: notes,
                        maxLines: 3,
                      ),
                      AppSpacing.gap,
                      Text(
                        'Line items',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (catalog.cached)
                        const Text('Showing cached inventory.'),
                      if (trigger == RequisitionTriggerType.lowStockAlert)
                        TextButton(
                          onPressed: lowStock.isEmpty
                              ? null
                              : () => prefill(lowStock),
                          child: const Text('Prefill low-stock items'),
                        ),
                      for (final line in lines) ...[
                        AppSpacing.smallGap,
                        lineCard(line, byId),
                      ],
                      TextButton.icon(
                        onPressed: () => setState(() => lines.add(_FormLine())),
                        icon: const Icon(Icons.add),
                        label: const Text('Add item'),
                      ),
                      AppSpacing.gap,
                      ElevatedButton(
                        onPressed: busy ? null : () => save(byId),
                        child: Text(busy ? 'Saving…' : 'Save draft'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
