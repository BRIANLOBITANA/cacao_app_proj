import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/weights.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../data/requisitions_repository.dart';
import '../../../models/purchase_receiving.dart';
import '../../requisitions/requisition_providers.dart';
import '../../requisitions/requisition_values.dart';
import '../../inventory/inventory_providers.dart';
import '../../inventory/wet_locations.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';

final _receivingItemProvider = FutureProvider.autoDispose.family(
  (ref, String id) => ref.watch(inventoryProvider).getInventoryItem(id),
);

class ReceivingScreen extends ConsumerWidget {
  const ReceivingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffProvider).value;
    final queue = ref.watch(receivingQueueProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receiving'),
        actions: [
          if (staff != null)
            IconButton(
              icon: const Icon(Icons.assignment_late_outlined),
              tooltip: 'Open delivery discrepancies',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const _DiscrepancyScreen(),
                ),
              ),
            ),
        ],
      ),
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
  final _rack = TextEditingController();
  String? _receivingId;
  String? _batchCode;
  int _days = 6;
  String? _batchId;
  int _queuedQuantity = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    _box.dispose();
    _rack.dispose();
    super.dispose();
  }

  Future<void> _receive({required bool isDry}) async {
    if (_submitting || _form.currentState?.validate() != true) return;
    final actor = ref.read(staffProvider).value;
    if (actor == null) return;
    setState(() => _submitting = true);
    final entry = widget.entry;
    final amount = isDry || entry.receipt.pricingUnit == 'kg'
        ? parseKgToGrams(_quantity.text)!
        : int.parse(_quantity.text.trim());
    final repo = ref.read(requisitionsProvider);
    final inventory = ref.read(inventoryProvider);
    final notifications = ref.read(fermentationNotificationsProvider);
    String? code;
    try {
      code = entry.receipt.isWetBeans
          ? _batchCode ??= await ref
                .read(batchCodesProvider)
                .next(startedAt: DateTime.now())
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
      receivingId: _receivingId ??= repo.newReceivingId(),
      quantity: amount,
      note: _note.text,
      actor: actor,
      fermentationBatchId: _batchId,
      boxNumber: entry.receipt.isWetBeans ? _box.text : null,
      durationHours: entry.receipt.isWetBeans ? _days * 24 : null,
      batchCode: code,
      storageLocation: isDry ? _rack.text : null,
    );
    setState(() => _queuedQuantity += amount);
    appMessage('Delivery queued.');
    unawaited(
      operation
          .then((batchId) async {
            if (batchId != null) {
              try {
                final batch = await inventory.getFermentationBatch(batchId);
                if (batch == null) throw StateError('Batch could not be read.');
                await notifications.schedule(
                  batchId,
                  fermentationBoxLabel(batch.boxNumber),
                  batch.endsAt.toDate(),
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
          .closeBeanDelivery(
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
    final catalog = receipt.isWetBeans
        ? null
        : ref.watch(_receivingItemProvider(receipt.itemId));
    final item = catalog?.value;
    final isDry =
        item?.category == InventoryCategory.bean &&
        item?.variant == InventoryVariant.dried &&
        item?.unit == InventoryUnit.g;
    final isBean = receipt.isWetBeans || isDry;
    final usesKg = isBean || receipt.pricingUnit == 'kg';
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
          if (catalog?.isLoading == true)
            const Text('Checking the inventory item…'),
          if (catalog?.hasError == true ||
              (catalog?.hasValue == true && item == null))
            const Text('The inventory item could not be loaded.'),
          if (!receipt.isFullyReceived &&
              !_submitting &&
              (receipt.isWetBeans || item != null))
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _quantity,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: usesKg,
                    ),
                    decoration: InputDecoration(
                      labelText: receipt.isWetBeans
                          ? 'Delivered wet weight (kg)'
                          : isDry
                          ? 'Delivered dry weight (kg)'
                          : 'Accepted quantity',
                    ),
                    validator: (value) {
                      final amount = usesKg
                          ? parseKgToGrams(value)
                          : int.tryParse(value ?? '');
                      return amount == null ||
                              amount <= 0 ||
                              (!isBean && amount > remaining)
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
                  ] else if (isDry)
                    TextFormField(
                      controller: _rack,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Storage rack',
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Enter a storage rack.'
                          : null,
                    )
                  else if (item?.category == InventoryCategory.bean)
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
                        : () => _receive(isDry: isDry),
                    child: const Text('Receive delivery'),
                  ),
                  if (isBean && receipt.receivedQuantity > 0 && remaining > 0)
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
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${quantityLabel(event.quantity, event.beanType == null ? receipt.pricingUnit : 'kg')} · ${event.receivedAt.toDate().toLocal()}',
                    ),
                    subtitle: Text(
                      [
                        if (event.note.isNotEmpty) event.note,
                        if (event.varianceG != null) _varianceLabel(event),
                        if (event.discrepancyStatus == 'resolved') 'Resolved',
                        if (event.storageLocation != null)
                          'Rack ${event.storageLocation}',
                        if (event.fermentationBatchId != null)
                          'Fermentation ${event.fermentationBatchId}',
                      ].join(' · '),
                    ),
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

String _varianceLabel(PurchaseReceiving event) => switch (event.varianceType) {
  'shortage' => '${formatKg(event.varianceG!.abs())} kg shortage',
  'excess' => '${formatKg(event.varianceG!)} kg excess',
  _ => 'Weights match',
};

class _DiscrepancyScreen extends ConsumerStatefulWidget {
  const _DiscrepancyScreen();

  @override
  ConsumerState<_DiscrepancyScreen> createState() => _DiscrepancyScreenState();
}

class _DiscrepancyScreenState extends ConsumerState<_DiscrepancyScreen> {
  late var _stream = ref
      .read(requisitionsProvider)
      .watchOpenReceivingDiscrepancies();
  Object? _loggedError;

  void _retry() => setState(() {
    _loggedError = null;
    _stream = ref.read(requisitionsProvider).watchOpenReceivingDiscrepancies();
  });
  final _saving = <String>{};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Delivery discrepancies')),
    body: StreamBuilder(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          if (!identical(_loggedError, error)) {
            _loggedError = error;
            debugPrint('Delivery discrepancies query failed: $error');
          }
          final code = error is FirebaseException ? error.code : null;
          final denied =
              code == 'permission-denied' || code == 'unauthenticated';
          final network =
              code == 'unavailable' ||
              code == 'deadline-exceeded' ||
              code == 'network-request-failed';
          return Center(
            child: Padding(
              padding: AppSpacing.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    denied
                        ? Icons.lock_outline
                        : network
                        ? Icons.wifi_off
                        : Icons.error_outline,
                  ),
                  AppSpacing.smallGap,
                  const Text("Couldn't load discrepancies"),
                  Text(
                    denied
                        ? "You don't have access to this screen"
                        : network
                        ? 'Check your connection and try again.'
                        : 'Please try again in a moment.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        final docs = snapshot.data?.docs;
        if (docs == null) {
          return const AppAsyncState('Loading discrepancies…', loading: true);
        }
        if (docs.isEmpty) {
          return const AppAsyncState('No open delivery discrepancies.');
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final event = PurchaseReceiving.fromFirestore(doc);
            final reference = doc.reference.parent.parent?.id ?? doc.id;
            return ListTile(
              title: Text(_varianceLabel(event)),
              subtitle: Text(
                [
                  'Receipt $reference',
                  if (event.storageLocation != null)
                    'Rack ${event.storageLocation}',
                  if (event.note.isNotEmpty) event.note,
                ].join(' · '),
              ),
              trailing: TextButton(
                onPressed: _saving.contains(doc.reference.path)
                    ? null
                    : () async {
                        final actor = ref.read(staffProvider).value;
                        if (actor == null) return;
                        setState(() => _saving.add(doc.reference.path));
                        try {
                          await ref
                              .read(requisitionsProvider)
                              .resolveReceivingDiscrepancy(
                                receiving: doc.reference,
                                actor: actor,
                              );
                        } catch (error) {
                          debugPrint(
                            'Resolving delivery discrepancy failed: $error',
                          );
                          appMessage(
                            error is FirebaseException &&
                                    error.code == 'permission-denied'
                                ? "You don't have access to resolve this discrepancy."
                                : 'Could not resolve discrepancy. Please try again.',
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _saving.remove(doc.reference.path));
                          }
                        }
                      },
                child: const Text('Resolve'),
              ),
            );
          },
        );
      },
    ),
  );
}

class DryStorageScreen extends ConsumerStatefulWidget {
  const DryStorageScreen({super.key});

  @override
  ConsumerState<DryStorageScreen> createState() => _DryStorageScreenState();
}

class _DryStorageScreenState extends ConsumerState<DryStorageScreen> {
  late final _lots = ref.read(inventoryProvider).watchDryStorage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dried bean storage')),
    body: StreamBuilder(
      stream: _lots,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppAsyncState('Could not load storage. ${snapshot.error}');
        }
        final docs = snapshot.data?.docs;
        if (docs == null) {
          return const AppAsyncState('Loading storage…', loading: true);
        }
        if (docs.isEmpty) {
          return const AppAsyncState('No dried bean lots recorded.');
        }
        return ListView(
          children: [
            for (final doc in docs)
              ListTile(
                title: Text('Rack ${doc.data()['storageLocation']}'),
                subtitle: Text(
                  '${doc.data()['supplierName']} · ${formatKg(doc.data()['weightG'] as int)} kg received\n'
                  '${doc.data()['batchCode']}',
                ),
              ),
          ],
        );
      },
    ),
  );
}
