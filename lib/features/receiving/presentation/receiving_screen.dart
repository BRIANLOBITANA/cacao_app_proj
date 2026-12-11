import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/weights.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../data/requisitions_repository.dart';
import '../../requisitions/requisition_providers.dart';
import '../../requisitions/requisition_values.dart';
import '../../inventory/inventory_providers.dart';
import '../../inventory/wet_locations.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';

class ReceivingScreen extends ConsumerWidget {
  const ReceivingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffProvider).value;
    final queue = ref.watch(receivingQueueProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Receiving')),
      body: staff == null
          ? const AppAsyncState('Staff access is required for receiving.')
          : queue.when(
              loading: () => const AppAsyncState(
                'Loading outstanding deliveries…',
                loading: true,
              ),
              error: (error, _) => AppAsyncState(
                'Could not load receiving. $error',
                retry: () => ref.invalidate(receivingQueueProvider),
              ),
              data: (lines) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(receivingQueueProvider);
                  await ref.read(receivingQueueProvider.future);
                },
                child: ListView(
                  padding: AppSpacing.page,
                  children: [
                    const Text(
                      'Choose a purchased item when it physically arrives. Accepted quantities will update stock.',
                    ),
                    AppSpacing.smallGap,
                    if (lines.isEmpty)
                      const Text(
                        'No purchase receipt lines are waiting for delivery.',
                      ),
                    for (final entry in lines)
                      Card(
                        child: ListTile(
                          title: Text(entry.receipt.itemName),
                          subtitle: Text(
                            '${entry.header.requisitionNo} · ${entry.assignment.supplierName}\n'
                            'Purchased ${quantityLabel(entry.receipt.quantity, entry.receipt.pricingUnit)} · Delivered ${quantityLabel(entry.receipt.receivedQuantity, entry.receipt.pricingUnit)} · Remaining ${quantityLabel(entry.receipt.remainingQuantity, entry.receipt.pricingUnit)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ReceivingDetailScreen(entry),
                              ),
                            );
                            ref.invalidate(receivingQueueProvider);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class ReceivingDetailScreen extends ConsumerStatefulWidget {
  const ReceivingDetailScreen(this.entry, {super.key, this.batches});
  final ReceivingQueueEntry entry;
  final Stream<List<FermentationBatch>>? batches;

  @override
  ConsumerState<ReceivingDetailScreen> createState() => _ReceivingDetailState();
}

class _ReceivingDetailState extends ConsumerState<ReceivingDetailScreen> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  final _box = TextEditingController();
  int _days = 6;
  String? _batchId;
  int _queuedQuantity = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    _box.dispose();
    super.dispose();
  }

  Future<void> _receive() async {
    if (_submitting || _form.currentState?.validate() != true) return;
    final actor = ref.read(staffProvider).value;
    if (actor == null) return;
    setState(() => _submitting = true);
    final entry = widget.entry;
    final amount = entry.receipt.pricingUnit == 'kg'
        ? parseKgToGrams(_quantity.text)!
        : int.parse(_quantity.text.trim());
    final repo = ref.read(requisitionsProvider);
    final startedAt = DateTime.now();
    final notifications = ref.read(fermentationNotificationsProvider);
    String? code;
    try {
      code = entry.receipt.isWetBeans
          ? await ref.read(batchCodesProvider).next(startedAt: startedAt)
          : null;
    } catch (error) {
      appMessage('Could not prepare the fermentation record: $error');
      if (mounted) setState(() => _submitting = false);
      return;
    }
    if (!mounted) return;
    final operation = repo.recordReceiving(
      header: entry.header,
      assignment: entry.assignment,
      receipt: entry.receipt,
      receivingId: repo.newReceivingId(),
      quantity: amount,
      note: _note.text,
      actor: actor,
      fermentationBatchId: _batchId,
      boxNumber: entry.receipt.isWetBeans ? _box.text : null,
      durationHours: entry.receipt.isWetBeans ? _days * 24 : null,
      batchCode: code,
    );
    setState(() => _queuedQuantity += amount);
    appMessage('Delivery queued.');
    unawaited(
      operation
          .then((batchId) async {
            if (batchId != null && code != null) {
              try {
                await notifications.schedule(
                  batchId,
                  fermentationBoxLabel(_box.text),
                  startedAt.add(Duration(days: _days)),
                  userId: actor.uid,
                );
              } catch (error) {
                appMessage(
                  'Delivery saved, but the fermentation reminder could not be scheduled: $error',
                );
              }
            }
            if (mounted) {
              _quantity.clear();
              _note.clear();
              ref.invalidate(receivingQueueProvider);
              Navigator.of(context).pop();
            }
          })
          .catchError((Object error) {
            if (mounted) {
              setState(() {
                _submitting = false;
                _queuedQuantity -= amount;
              });
            }
            appMessage('Delivery could not sync. $error');
          }),
    );
  }

  Future<void> _closeShortDelivery() async {
    final actor = ref.read(staffProvider).value;
    if (actor == null || _note.text.trim().isEmpty) {
      appMessage('Explain the shortage in the delivery note.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(requisitionsProvider)
          .closeWetDelivery(
            header: widget.entry.header,
            assignment: widget.entry.assignment,
            receipt: widget.entry.receipt,
            note: _note.text,
            actor: actor,
          );
      ref.invalidate(receivingQueueProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      appMessage('Could not close the delivery: $error');
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final receipt = entry.receipt;
    final remaining =
        receipt.quantity - receipt.receivedQuantity - _queuedQuantity;
    final key = (
      id: entry.header.id,
      assignmentId: entry.assignment.id,
      receiptId: receipt.id,
    );
    final path =
        'requisitions/${entry.header.id}/assignments/${entry.assignment.id}/receipts/${receipt.id}';
    final deliveries = ref.watch(receivingsProvider(key));
    final movements = ref.watch(receiptMovementsProvider(path));
    return Scaffold(
      appBar: AppBar(title: Text('Receive ${receipt.itemName}')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text('Requisition ${entry.header.requisitionNo}'),
          Text('Supplier: ${entry.assignment.supplierName}'),
          Text('Receipt: ${receipt.receiptNo}'),
          Text(
            'Purchased ${quantityLabel(receipt.quantity, receipt.pricingUnit)} · Delivered ${quantityLabel(receipt.receivedQuantity + _queuedQuantity, receipt.pricingUnit)} · ${remaining >= 0 ? 'Remaining ${quantityLabel(remaining, receipt.pricingUnit)}' : 'Excess ${quantityLabel(-remaining, receipt.pricingUnit)}'}',
          ),
          if (receipt.deliveryClosed && receipt.deliveryCloseNote != null)
            Text('Short delivery closed: ${receipt.deliveryCloseNote}'),
          AppSpacing.gap,
          if (!receipt.isFullyReceived && !_submitting)
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _quantity,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: receipt.pricingUnit == 'kg',
                    ),
                    decoration: InputDecoration(
                      labelText: receipt.isWetBeans
                          ? 'Delivered wet weight (kg)'
                          : 'Accepted quantity',
                    ),
                    validator: (value) {
                      final amount = receipt.pricingUnit == 'kg'
                          ? parseKgToGrams(value)
                          : int.tryParse(value ?? '');
                      return amount == null ||
                              amount <= 0 ||
                              (!receipt.isWetBeans && amount > remaining)
                          ? 'Enter a positive quantity within the remaining amount.'
                          : null;
                    },
                  ),
                  TextFormField(
                    controller: _note,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Delivery note or discrepancy',
                    ),
                  ),
                  if (receipt.isWetBeans) ...[
                    Text(
                      'Choose a fermentation box',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    StreamBuilder<List<FermentationBatch>>(
                      stream:
                          widget.batches ??
                          ref.read(inventoryProvider).watchActiveBatches(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Text('Could not load boxes. Try again.');
                        }
                        if (!snapshot.hasData) {
                          return const LinearProgressIndicator();
                        }
                        final active = snapshot.data!
                            .where(
                              (batch) =>
                                  batch.status == FermentationStatus.fermenting,
                            )
                            .toList();
                        return Row(
                          children: [
                            for (final number in ['1', '2'])
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Card(
                                    child: InkWell(
                                      onTap:
                                          active.any(
                                            (batch) =>
                                                fermentationBoxNumber(
                                                  batch.boxNumber,
                                                ) ==
                                                number,
                                          )
                                          ? null
                                          : () => setState(
                                              () => _box.text = number,
                                            ),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 80,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Box $number',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium,
                                              ),
                                              Text(() {
                                                final occupant = active
                                                    .where(
                                                      (batch) =>
                                                          fermentationBoxNumber(
                                                            batch.boxNumber,
                                                          ) ==
                                                          number,
                                                    )
                                                    .firstOrNull;
                                                if (occupant == null) {
                                                  return _box.text == number
                                                      ? 'Free · selected'
                                                      : 'Free';
                                                }
                                                final days = occupant.endsAt
                                                    .toDate()
                                                    .difference(DateTime.now())
                                                    .inDays;
                                                return days <= 0
                                                    ? 'In use · due now'
                                                    : 'In use · $days days left';
                                              }()),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final days in [5, 6, 7])
                          ChoiceChip(
                            label: Text('$days days'),
                            selected: _days == days,
                            onSelected: (_) => setState(() => _days = days),
                          ),
                      ],
                    ),
                    Text(
                      'Expected finish: ${DateTime.now().add(Duration(days: _days)).toLocal().toString().substring(0, 16)}',
                    ),
                  ] else
                    StreamBuilder(
                      stream: ref.read(inventoryProvider).watchActiveBatches(),
                      builder: (context, snapshot) {
                        final available = (snapshot.data ?? [])
                            .where((batch) => batch.receiptPath == null)
                            .toList();
                        return DropdownButtonFormField<String>(
                          initialValue: _batchId,
                          decoration: const InputDecoration(
                            labelText: 'Link a fermentation record',
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Add directly to stock'),
                            ),
                            for (final batch in available)
                              DropdownMenuItem(
                                value: batch.id,
                                child: Text(
                                  '${fermentationBoxLabel(batch.boxNumber)} · ${batch.supplier ?? 'Supplier unknown'}',
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _batchId = value),
                        );
                      },
                    ),
                  AppSpacing.gap,
                  FilledButton(
                    onPressed:
                        _submitting ||
                            (receipt.isWetBeans && _box.text.trim().isEmpty)
                        ? null
                        : _receive,
                    child: const Text('Receive delivery'),
                  ),
                  if (receipt.isWetBeans &&
                      receipt.receivedQuantity > 0 &&
                      remaining > 0)
                    TextButton(
                      onPressed: _submitting ? null : _closeShortDelivery,
                      child: const Text('Close short delivery'),
                    ),
                ],
              ),
            ),
          AppSpacing.gap,
          Text(
            'Delivery history',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          deliveries.when(
            loading: () => const Text('Loading deliveries…'),
            error: (error, _) => Text('Could not load deliveries: $error'),
            data: (events) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (events.isEmpty)
                  const Text('No individual deliveries recorded.'),
                for (final event in events)
                  Text(
                    '${quantityLabel(event.quantity, receipt.pricingUnit)} · ${event.receivedAt.toDate().toLocal()} · ${event.recordedBy}${event.note.isEmpty ? '' : ' · ${event.note}'}${event.fermentationBatchId == null ? '' : ' · Linked to fermentation'}',
                  ),
              ],
            ),
          ),
          AppSpacing.gap,
          Text(
            'Linked stock movements',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          movements.when(
            loading: () => const Text('Loading movements…'),
            error: (error, _) => Text('Could not load stock movements: $error'),
            data: (items) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (items.isEmpty) const Text('No stock movement linked yet.'),
                for (final movement in items)
                  Text(
                    '${movement.quantity} · ${movement.reason} · ${movement.id}',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
