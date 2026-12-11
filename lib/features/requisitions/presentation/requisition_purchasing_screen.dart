import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/consolidator.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/supplier.dart';
import '../../../models/requisition_item.dart';
import '../requisition_providers.dart';
import 'requisition_assignment_screen.dart';

class RequisitionPurchasingScreen extends ConsumerStatefulWidget {
  const RequisitionPurchasingScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<RequisitionPurchasingScreen> createState() =>
      _PurchasingState();
}

class _PurchasingState extends ConsumerState<RequisitionPurchasingScreen> {
  final form = GlobalKey<FormState>();
  String? consolidatorId, supplierId, dryLineId;
  bool busy = false;

  Future<void> assign(
    Consolidator consolidator,
    Supplier supplier,
    RequisitionItem? dryLine,
  ) async {
    if (busy || !form.currentState!.validate()) return;
    final actor = ref.read(staffProvider).value;
    final header = ref.read(entryProvider(widget.id)).value?.requisition;
    if (actor == null || header == null) return;
    if (!await confirmAction(
          context,
          'Assign consolidator?',
          '${consolidator.name} will buy from ${supplier.name}.',
          'Assign',
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final operation = ref
        .read(requisitionsProvider)
        .assign(header, actor, consolidator, supplier, dryLine: dryLine);
    unawaited(
      operation.catchError(
        (Object error) => appMessage(
          'Assignment could not sync. Reopen this requisition. $error',
        ),
      ),
    );
    appMessage('Assignment queued.');
    setState(() => busy = false);
  }

  Future<void> markDone() async {
    final actor = ref.read(staffProvider).value;
    final header = ref.read(entryProvider(widget.id)).value?.requisition;
    if (actor == null || header == null) return;
    if (!await confirmAction(
          context,
          'Mark purchasing done?',
          'Receipts can still be recorded on issued assignments. Reconciliation follows.',
          'Mark done',
        ) ||
        !mounted) {
      return;
    }
    final operation = ref
        .read(requisitionsProvider)
        .markPurchased(header, actor);
    unawaited(
      operation.catchError(
        (Object error) =>
            appMessage('Purchasing status could not sync. $error'),
      ),
    );
    appMessage('Purchasing update queued.');
  }

  @override
  Widget build(BuildContext context) {
    final entry = ref.watch(entryProvider(widget.id));
    final partners = ref.watch(partnersProvider);
    final assignments = ref.watch(assignmentsProvider(widget.id));
    final actor = ref.watch(staffProvider).value;
    final requested = ref.watch(detailProvider(widget.id));
    final requestLines = requested.value?.lines;
    final dryLines =
        requestLines?.where((line) => line.kind == 'dryBeans').toList() ?? [];
    final dryLine = dryLines.where((line) => line.id == dryLineId).firstOrNull;
    final needsDrySelection =
        dryLines.isNotEmpty &&
        requestLines?.every((line) => line.kind == 'dryBeans') == true;
    final hasPurchaseProof =
        assignments.value?.any(
          (assignment) =>
              assignment.status == AssignmentStatus.issued &&
              assignment.amountIssued != null &&
              (assignment.receiptIds?.isNotEmpty == true ||
                  assignment.closedWithoutDryPurchase),
        ) ??
        false;
    return Scaffold(
      appBar: AppBar(title: const Text('Purchasing')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.page,
          children: [
            entry.when(
              loading: () =>
                  const AppAsyncState('Loading requisition…', loading: true),
              error: (e, _) => AppAsyncState(
                'Could not load requisition. $e',
                retry: () => ref.invalidate(entryProvider(widget.id)),
              ),
              data: (value) {
                if (value == null) {
                  return const AppAsyncState('Requisition unavailable.');
                }
                final header = value.requisition;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      header.requisitionNo,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(switch (header.status) {
                      RequisitionStatus.approved =>
                        assignments.value == null
                            ? 'Loading the next purchasing step…'
                            : assignments.value!.isEmpty
                            ? 'Next: choose a buyer and supplier below.'
                            : 'Next: open an assignment to issue cash and record receipts. Mark purchasing done when the purchase is recorded.',
                      RequisitionStatus.purchased => 'Next: record physical deliveries in Receiving, then open each assignment to settle the cash.',
                      RequisitionStatus.reconciled =>
                        'Purchasing and cash settlement are complete.',
                      _ => 'This request is not ready for purchasing.',
                    }),
                    AppSpacing.smallGap,
                    Wrap(
                      spacing: AppSpacing.small,
                      children: [
                        StatusBadge.requisition(header.status),
                        if (value.pending) const PendingSyncIcon(),
                      ],
                    ),
                    AppSpacing.gap,
                    if (header.status == RequisitionStatus.approved) ...[
                      Text(
                        'Assign consolidator',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => ref.invalidate(partnersProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Refresh names'),
                        ),
                      ),
                      AppSpacing.smallGap,
                      partners.when(
                        loading: () => const AppAsyncState(
                          'Loading partners…',
                          loading: true,
                        ),
                        error: (e, _) => AppAsyncState(
                          'Could not load partners. $e',
                          retry: () => ref.invalidate(partnersProvider),
                        ),
                        data: (data) => Form(
                          key: form,
                          child: Column(
                            children: [
                              if (data.cached)
                                const Text(
                                  'Showing cached partners. Confirm details before assigning.',
                                ),
                              if (!data.consolidators.any((c) => c.isActive))
                                const Text(
                                  'No active consolidators. Ask an administrator to add one.',
                                ),
                              if (dryLines.isNotEmpty) ...[
                                DropdownButtonFormField<String>(
                                  initialValue: dryLine?.id,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Purchase line',
                                  ),
                                  items: [
                                    if (!needsDrySelection)
                                      const DropdownMenuItem(
                                        value: '',
                                        child: Text('Wet beans or other items'),
                                      ),
                                    for (final line in dryLines)
                                      DropdownMenuItem(
                                        value: line.id,
                                        child: Text(line.itemName),
                                      ),
                                  ],
                                  onChanged: (id) => setState(() {
                                    dryLineId = id;
                                    supplierId = null;
                                  }),
                                  validator: (_) =>
                                      needsDrySelection && dryLine == null
                                      ? 'Select a dried-bean line.'
                                      : null,
                                ),
                                AppSpacing.gap,
                              ],
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: consolidatorId,
                                decoration: const InputDecoration(
                                  labelText: 'Consolidator *',
                                ),
                                items: [
                                  for (final c in data.consolidators.where(
                                    (c) => c.isActive,
                                  ))
                                    DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name),
                                    ),
                                ],
                                onChanged: (id) =>
                                    setState(() => consolidatorId = id),
                                validator: (id) => id == null
                                    ? 'Select a consolidator.'
                                    : null,
                              ),
                              AppSpacing.gap,
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                key: ValueKey(dryLineId),
                                initialValue:
                                    data.suppliers.any(
                                      (s) =>
                                          s.id == supplierId &&
                                          (dryLine == null || s.isApproved),
                                    )
                                    ? supplierId
                                    : null,
                                decoration: InputDecoration(
                                  labelText: dryLine == null
                                      ? 'Supplier *'
                                      : 'Approved seller *',
                                ),
                                items: [
                                  for (final s in data.suppliers.where(
                                    (s) => dryLine == null || s.isApproved,
                                  ))
                                    DropdownMenuItem(
                                      value: s.id,
                                      child: Text(s.name),
                                    ),
                                ],
                                onChanged: (id) =>
                                    setState(() => supplierId = id),
                                validator: (id) =>
                                    id == null ? 'Select a supplier.' : null,
                              ),
                              AppSpacing.gap,
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed:
                                      busy ||
                                          consolidatorId == null ||
                                          requestLines == null ||
                                          (needsDrySelection &&
                                              dryLine == null) ||
                                          !data.suppliers.any(
                                            (s) =>
                                                s.id == supplierId &&
                                                (dryLine == null ||
                                                    s.isApproved),
                                          )
                                      ? null
                                      : () => assign(
                                          data.consolidators.firstWhere(
                                            (c) => c.id == consolidatorId,
                                          ),
                                          data.suppliers.firstWhere(
                                            (s) => s.id == supplierId,
                                          ),
                                          dryLine,
                                        ),
                                  child: const Text('Assign consolidator'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AppSpacing.gap,
                      if (actor?.role == UserRole.procurementOfficer) ...[
                        OutlinedButton(
                          onPressed: hasPurchaseProof ? markDone : null,
                          child: const Text('Mark purchasing done'),
                        ),
                        if (!hasPurchaseProof)
                          const Text(
                            'Record a cash advance and a receipt or close a rejected dried-bean purchase first.',
                          ),
                      ],
                      AppSpacing.gap,
                    ],
                  ],
                );
              },
            ),
            Text('Assignments', style: Theme.of(context).textTheme.titleMedium),
            AppSpacing.smallGap,
            assignments.when(
              loading: () =>
                  const AppAsyncState('Loading assignments…', loading: true),
              error: (e, _) => AppAsyncState(
                'Could not load all assignments. $e',
                retry: () => ref.invalidate(assignmentsProvider(widget.id)),
              ),
              data: (list) => list.isEmpty
                  ? const AppAsyncState('No consolidators assigned yet.')
                  : Column(
                      children: [
                        for (final a in list) ...[
                          AppListRow(
                            title: a.consolidatorName,
                            subtitle:
                                'Supplier: ${a.supplierName} · ${switch (a.status) {
                                  AssignmentStatus.assigned => a.isDryPurchase ? (a.agreedQuoteId == null ? 'Dried beans · Needs quote' : 'Dried beans · Quote agreed') : 'Needs cash advance',
                                  AssignmentStatus.issued => 'Cash issued',
                                  AssignmentStatus.reconciled => 'Settled',
                                }}',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RequisitionAssignmentScreen(
                                  widget.id,
                                  a.id,
                                ),
                              ),
                            ),
                          ),
                          AppSpacing.smallGap,
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
