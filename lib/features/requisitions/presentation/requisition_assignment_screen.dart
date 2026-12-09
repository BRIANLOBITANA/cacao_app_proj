import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_form_fields.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/assignment_receipt.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/requisition_assignment.dart';
import '../requisition_providers.dart';
import '../requisition_values.dart';

class RequisitionAssignmentScreen extends ConsumerStatefulWidget {
  const RequisitionAssignmentScreen(this.id, this.assignmentId, {super.key});
  final String id, assignmentId;
  @override
  ConsumerState<RequisitionAssignmentScreen> createState() =>
      _AssignmentState();
}

class _ReceiptEntry {
  final quantity = TextEditingController();
  final price = TextEditingController();
  String? itemId;
  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

class _AssignmentState extends ConsumerState<RequisitionAssignmentScreen> {
  final cashForm = GlobalKey<FormState>();
  final receiptForm = GlobalKey<FormState>();
  final reconcileForm = GlobalKey<FormState>();
  final amountIssued = TextEditingController();
  final issuedBy = TextEditingController();
  final ackNo = TextEditingController();
  final receiptNo = TextEditingController();
  final amountReturned = TextEditingController();
  final reconciledBy = TextEditingController();
  final entries = <_ReceiptEntry>[_ReceiptEntry()];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    amountReturned.addListener(() {
      if (mounted) setState(() {});
    });
  }

  ({String id, String assignmentId}) get key =>
      (id: widget.id, assignmentId: widget.assignmentId);

  @override
  void dispose() {
    for (final c in [
      amountIssued,
      issuedBy,
      ackNo,
      receiptNo,
      amountReturned,
      reconciledBy,
    ]) {
      c.dispose();
    }
    for (final entry in entries) {
      entry.dispose();
    }
    super.dispose();
  }

  void queued(Future<void> operation, String label) {
    unawaited(
      operation.catchError(
        (Object error) =>
            appMessage('$label could not sync. Reopen this assignment. $error'),
      ),
    );
    appMessage('$label queued.');
  }

  Future<void> issue(RequisitionAssignment assignment, bool regular) async {
    if (busy || !cashForm.currentState!.validate()) return;
    final actor = ref.read(staffProvider).value;
    final partner = ref
        .read(partnersProvider)
        .value
        ?.suppliers
        .where((s) => s.id == assignment.supplierId)
        .firstOrNull;
    if (actor == null || partner == null || partner.isRegular != regular) {
      appMessage('Reload the supplier before issuing cash.');
      return;
    }
    if (!await confirmAction(
          context,
          'Record cash advance?',
          'This records the cashier and amount issued.',
          'Record cash',
        ) ||
        !mounted) {
      return;
    }
    queued(
      ref
          .read(requisitionsProvider)
          .issueCash(
            widget.id,
            assignment,
            partner,
            actor,
            amountIssued: parseCentavos(amountIssued.text)!,
            issuedByName: issuedBy.text,
            acknowledgmentReceiptNo: ackNo.text,
          ),
      'Cash advance',
    );
  }

  Future<void> addReceipt(
    RequisitionAssignment assignment,
    List<InventoryItem> items,
  ) async {
    if (busy || !receiptForm.currentState!.validate()) return;
    final itemById = {for (final item in items) item.id: item};
    final lines = <AssignmentReceipt>[];
    for (final entry in entries) {
      final item = itemById[entry.itemId];
      if (item == null) {
        appMessage('Select an inventory item on every line.');
        return;
      }
      lines.add(
        AssignmentReceipt(
          id: '',
          receiptNo: receiptNo.text.trim(),
          itemId: item.id,
          itemName: item.name,
          quantity: int.parse(entry.quantity.text.trim()),
          unitPrice: parseCentavos(entry.price.text)!,
        ),
      );
    }
    queued(
      ref
          .read(requisitionsProvider)
          .addReceipts(
            widget.id,
            assignment,
            receiptNo: receiptNo.text,
            lines: lines,
          ),
      'Receipt',
    );
    receiptNo.clear();
    setState(() {
      for (final entry in entries) {
        entry.dispose();
      }
      entries
        ..clear()
        ..add(_ReceiptEntry());
    });
    ref.invalidate(receiptsProvider(key));
  }

  Future<void> reconcile(
    RequisitionAssignment assignment,
    List<AssignmentReceipt> lines,
  ) async {
    if (busy || !reconcileForm.currentState!.validate()) return;
    final actor = ref.read(staffProvider).value;
    final header = ref.read(entryProvider(widget.id)).value?.requisition;
    if (actor == null || header == null || assignment.amountIssued == null) {
      return;
    }
    final returned = parseCentavos(amountReturned.text)!;
    final difference = cashDifference(
      assignment.amountIssued!,
      lines,
      returned,
    );
    final message = difference == BigInt.zero
        ? 'Stock will be added for every receipt line.'
        : 'Difference: ${signedAmountPesos(difference)}. The cash does not balance. Continue anyway?';
    if (!await confirmAction(
          context,
          'Reconcile assignment?',
          message,
          'Reconcile',
        ) ||
        !mounted) {
      return;
    }
    queued(
      ref
          .read(requisitionsProvider)
          .reconcile(
            header,
            assignment,
            actor,
            amountReturned: returned,
            reconciledByName: reconciledBy.text,
          ),
      'Reconciliation',
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignment = ref.watch(assignmentProvider(key));
    final receipts = ref.watch(receiptsProvider(key));
    final partners = ref.watch(partnersProvider);
    final catalog = ref.watch(catalogProvider);
    final header = ref.watch(entryProvider(widget.id)).value?.requisition;
    return Scaffold(
      appBar: AppBar(title: const Text('Assignment')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.page,
          children: [
            assignment.when(
              loading: () =>
                  const AppAsyncState('Loading assignment…', loading: true),
              error: (e, _) => AppAsyncState(
                'Could not load assignment. $e',
                retry: () => ref.invalidate(assignmentProvider(key)),
              ),
              data: (entry) {
                if (entry == null) {
                  return const AppAsyncState('Assignment unavailable.');
                }
                final a = entry.assignment;
                final supplier = partners.value?.suppliers
                    .where((s) => s.id == a.supplierId)
                    .firstOrNull;
                final canReceipt =
                    a.status == AssignmentStatus.issued &&
                    header?.status != RequisitionStatus.reconciled;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      a.consolidatorName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text('Supplier: ${a.supplierName}'),
                    AppSpacing.smallGap,
                    Wrap(
                      spacing: AppSpacing.small,
                      children: [
                        StatusBadge.assignment(a.status),
                        if (entry.pending) const PendingSyncIcon(),
                      ],
                    ),
                    AppSpacing.gap,
                    if (a.status == AssignmentStatus.assigned) ...[
                      Text(
                        'Record cash advance',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      AppSpacing.gap,
                      Form(
                        key: cashForm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppFormField(
                              label: 'Amount issued',
                              requiredField: true,
                              controller: amountIssued,
                              prefix: '₱',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (v) => parseCentavos(v ?? '') == null
                                  ? 'Enter an amount in pesos.'
                                  : null,
                            ),
                            AppSpacing.gap,
                            AppFormField(
                              label: 'Cashier’s name',
                              requiredField: true,
                              controller: issuedBy,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter the cashier’s name.'
                                  : null,
                            ),
                            if (supplier?.isRegular == true) ...[
                              AppSpacing.gap,
                              AppFormField(
                                label: 'Acknowledgment receipt number',
                                requiredField: true,
                                controller: ackNo,
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Enter the acknowledgment receipt number.'
                                    : null,
                              ),
                            ],
                            AppSpacing.gap,
                            ElevatedButton(
                              onPressed: supplier == null
                                  ? null
                                  : () => issue(a, supplier.isRegular),
                              child: const Text('Record cash advance'),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Text(
                        'Cash issued: ${pesos(a.amountIssued ?? 0)} by ${a.issuedByName ?? 'Unknown'}',
                      ),
                      if (a.acknowledgmentReceiptNo != null)
                        Text(
                          'Acknowledgment receipt: ${a.acknowledgmentReceiptNo}',
                        ),
                      AppSpacing.gap,
                    ],
                    Text(
                      'Purchase receipts',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    AppSpacing.smallGap,
                    receipts.when(
                      loading: () => const AppAsyncState(
                        'Loading all receipts…',
                        loading: true,
                      ),
                      error: (e, _) => AppAsyncState(
                        'Could not load complete receipts. $e',
                        retry: () => ref.invalidate(receiptsProvider(key)),
                      ),
                      data: (lines) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (lines.isEmpty)
                            const AppAsyncState('No receipt lines yet.'),
                          for (final line in lines) ...[
                            AppListRow(
                              title: line.itemName,
                              subtitle:
                                  '${line.receiptNo} · ${line.quantity} × ${pesos(line.unitPrice)} = ${amountPesos(receiptAmount(line))}',
                            ),
                            AppSpacing.smallGap,
                          ],
                          Text(
                            'Receipt total: ${amountPesos(receiptTotal(lines))}',
                          ),
                          AppSpacing.gap,
                          if (a.status == AssignmentStatus.reconciled) ...[
                            Text(
                              'Cash returned: ${pesos(a.amountReturned ?? 0)} by ${a.reconciledByName ?? 'Unknown'}',
                            ),
                            Text(
                              'Difference: ${signedAmountPesos(cashDifference(a.amountIssued ?? 0, lines, a.amountReturned ?? 0))}',
                            ),
                          ] else if (header?.status ==
                                  RequisitionStatus.purchased &&
                              lines.isNotEmpty) ...[
                            Text(
                              'Reconcile',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            AppSpacing.gap,
                            Form(
                              key: reconcileForm,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppFormField(
                                    label: 'Amount returned',
                                    requiredField: true,
                                    controller: amountReturned,
                                    prefix: '₱',
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    validator: (v) =>
                                        parseCentavos(v ?? '') == null
                                        ? 'Enter an amount in pesos.'
                                        : null,
                                  ),
                                  AppSpacing.gap,
                                  AppFormField(
                                    label: 'Reconciled by',
                                    requiredField: true,
                                    controller: reconciledBy,
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? 'Enter the reconciler’s name.'
                                        : null,
                                  ),
                                  AppSpacing.gap,
                                  Text(
                                    'Difference: ${signedAmountPesos(cashDifference(a.amountIssued ?? 0, lines, parseCentavos(amountReturned.text) ?? 0))}',
                                    style: TextStyle(
                                      color:
                                          cashDifference(
                                                a.amountIssued ?? 0,
                                                lines,
                                                parseCentavos(
                                                      amountReturned.text,
                                                    ) ??
                                                    0,
                                              ) ==
                                              BigInt.zero
                                          ? Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                          : Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                  AppSpacing.smallGap,
                                  ElevatedButton(
                                    onPressed: () => reconcile(a, lines),
                                    child: const Text('Reconcile assignment'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (canReceipt) ...[
                      AppSpacing.gap,
                      Text(
                        'Record purchase receipt',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      AppSpacing.gap,
                      catalog.when(
                        loading: () => const AppAsyncState(
                          'Loading inventory…',
                          loading: true,
                        ),
                        error: (e, _) => AppAsyncState(
                          'Could not load inventory. $e',
                          retry: () => ref.invalidate(catalogProvider),
                        ),
                        data: (data) => Form(
                          key: receiptForm,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (data.cached)
                                const Text('Showing cached inventory.'),
                              AppFormField(
                                label: 'Receipt number',
                                requiredField: true,
                                controller: receiptNo,
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Enter the receipt number.'
                                    : null,
                              ),
                              for (var i = 0; i < entries.length; i++) ...[
                                AppSpacing.gap,
                                DropdownButtonFormField<String>(
                                  key: ValueKey(entries[i]),
                                  isExpanded: true,
                                  initialValue: entries[i].itemId,
                                  decoration: const InputDecoration(
                                    labelText: 'Inventory item *',
                                  ),
                                  items: [
                                    for (final item in data.items)
                                      DropdownMenuItem(
                                        value: item.id,
                                        child: Text(item.name),
                                      ),
                                  ],
                                  onChanged: (id) =>
                                      setState(() => entries[i].itemId = id),
                                  validator: (id) => id == null
                                      ? 'Select an inventory item.'
                                      : null,
                                ),
                                AppSpacing.smallGap,
                                AppFormField(
                                  label:
                                      'Quantity (${data.items.where((item) => item.id == entries[i].itemId).firstOrNull?.unit.wireValue ?? 'g or pcs'})',
                                  requiredField: true,
                                  controller: entries[i].quantity,
                                  keyboardType: TextInputType.number,
                                  validator: (v) =>
                                      (int.tryParse((v ?? '').trim()) ?? 0) <= 0
                                      ? 'Enter a whole number greater than zero.'
                                      : null,
                                ),
                                AppSpacing.smallGap,
                                AppFormField(
                                  label: 'Unit price',
                                  requiredField: true,
                                  controller: entries[i].price,
                                  prefix: '₱',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: (v) =>
                                      parseCentavos(v ?? '') == null
                                      ? 'Enter a price in pesos.'
                                      : null,
                                ),
                                if (entries.length > 1)
                                  TextButton(
                                    onPressed: () => setState(
                                      () => entries.removeAt(i).dispose(),
                                    ),
                                    child: const Text('Remove line'),
                                  ),
                              ],
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => entries.add(_ReceiptEntry()),
                                ),
                                icon: const Icon(Icons.add),
                                label: const Text('Add line'),
                              ),
                              ElevatedButton(
                                onPressed: () => addReceipt(a, data.items),
                                child: const Text('Record receipt'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
