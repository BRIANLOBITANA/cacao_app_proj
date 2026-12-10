import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/staff_session.dart';
import '../../../data/inventory_repository.dart';
import '../../../data/users_repository.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/stock_movement.dart';

final inventory = InventoryRepository(FirebaseFirestore.instance);
final users = UsersRepository(FirebaseFirestore.instance);
String get uid => FirebaseAuth.instance.currentUser!.uid;
String quantity(int value, InventoryUnit unit) => unit == InventoryUnit.g
    ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 3)} kg'
    : '$value pcs';
String status(InventoryItem item) => item.quantityOnHand == 0
    ? 'Out'
    : item.quantityOnHand <= item.reorderLevel
    ? 'Low'
    : 'In stock';
Color statusColor(InventoryItem item) => item.quantityOnHand == 0
    ? AppColors.alert
    : item.quantityOnHand <= item.reorderLevel
    ? AppColors.warning
    : AppColors.success;
void open(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coOpName =
        ref.watch(staffProvider).value?.displayCoOpName ??
        'San Pedro Cacao Co-op';
    const groups = [
      (
        'BEANS',
        [
          ('Stock', Icons.inventory_2_outlined, Color(0xFF76544B)),
          ('Batches', Icons.layers_outlined, Color(0xFF278844)),
          ('Scan', Icons.qr_code_scanner, Color(0xFF207E7B)),
        ],
      ),
      (
        'PROCESSING',
        [
          ('Fermenting', Icons.science_outlined, Color(0xFF783B67)),
          ('Drying', Icons.wb_sunny_outlined, Color(0xFFA97900)),
          ('Bagging', Icons.shopping_bag_outlined, Color(0xFFB75B2D)),
        ],
      ),
      (
        'MOVEMENT',
        [
          ('Receive', Icons.south_rounded, Color(0xFF278844)),
          ('Dispatch', Icons.north_rounded, Color(0xFF52646F)),
          ('Storage', Icons.warehouse_outlined, Color(0xFF76544B)),
        ],
      ),
      (
        'RECORDS',
        [
          ('Counts', Icons.fact_check_outlined, Color(0xFF207E7B)),
          ('Reports', Icons.bar_chart_rounded, Color(0xFF783B67)),
          ('Settings', Icons.tune_rounded, Color(0xFF52646F)),
        ],
      ),
    ];
    void select(String label) {
      switch (label) {
        case 'Stock':
          open(context, const StockScreen());
        case 'Scan':
          open(context, const ScanScreen());
        case 'Batches':
          open(context, const BatchScreen());
        case 'Fermenting':
          open(context, const BatchScreen(activeOnly: true));
        case 'Receive':
          open(
            context,
            const SelectItemScreen(title: 'Receive', action: 'receive'),
          );
        case 'Dispatch':
          open(
            context,
            const SelectItemScreen(title: 'Dispatch', action: 'dispatch'),
          );
        case 'Counts':
          open(
            context,
            const SelectItemScreen(title: 'Counts', action: 'count'),
          );
        case 'Reports':
          open(context, const ReportsScreen());
        case 'Settings':
          open(context, const InventorySettingsScreen());
        default:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label needs an additional model.')),
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Manage Inventory'),
            Text(
              'Cabinet · $coOpName',
              style: const TextStyle(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2E8D9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFAA8055),
                      width: 10,
                    ),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < groups.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                groups[i].$1,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  for (final tile in groups[i].$2)
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => select(tile.$1),
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 64,
                                              height: 64,
                                              decoration: BoxDecoration(
                                                color: tile.$3,
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                              ),
                                              child: Icon(
                                                tile.$2,
                                                color: Colors.white,
                                                size: 30,
                                              ),
                                            ),
                                            const SizedBox(height: 7),
                                            Text(
                                              tile.$1,
                                              maxLines: 1,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (i < 3)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFB9B9B9),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogList extends StatelessWidget {
  const CatalogList({
    super.key,
    required this.onSelected,
    this.search = '',
    this.filter = 'All',
  });
  final void Function(InventoryItem) onSelected;
  final String search;
  final String filter;
  @override
  Widget build(BuildContext context) => StreamBuilder<List<InventoryItem>>(
    stream: inventory.watchCatalog(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Could not load stock: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final items = snapshot.data!
          .where(
            (item) =>
                (item.name.toLowerCase().contains(search) ||
                    item.id.toLowerCase().contains(search)) &&
                (filter == 'All' || status(item) == filter),
          )
          .toList();
      if (items.isEmpty) return const Center(child: Text('No matching items'));
      return ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: items.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, thickness: 1, color: Color(0xFFD0D0D0)),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${item.id} · ${item.variant.wireValue.replaceAll('_', ' ')}',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  quantity(item.quantityOnHand, item.unit),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  status(item),
                  style: TextStyle(color: statusColor(item), fontSize: 12),
                ),
              ],
            ),
            onTap: () => onSelected(item),
          );
        },
      );
    },
  );
}

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  String search = '';
  String filter = 'All';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Stock')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search name or item code',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) =>
                setState(() => search = value.toLowerCase().trim()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final choice in ['All', 'Low', 'Out'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(choice),
                    selected: filter == choice,
                    onSelected: (_) => setState(() => filter = choice),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: CatalogList(
            search: search,
            filter: filter,
            onSelected: (item) => open(context, ItemScreen(id: item.id)),
          ),
        ),
      ],
    ),
  );
}

class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.id});
  final String id;
  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  int adjustment = 0;
  bool saving = false;
  @override
  Widget build(BuildContext context) => StreamBuilder<InventoryItem?>(
    stream: inventory.watchItem(widget.id),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('${snapshot.error}')),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final item = snapshot.data;
      if (item == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Item not found')),
        );
      }
      final step = item.unit == InventoryUnit.g ? 1000 : 1;
      return Scaffold(
        appBar: AppBar(title: Text(item.name)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${item.id} · ${item.variant.wireValue.replaceAll('_', ' ')}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('inventoryItems')
                  .doc(item.id)
                  .snapshots(includeMetadataChanges: true),
              builder: (context, writeState) =>
                  writeState.data?.metadata.hasPendingWrites == true
                  ? const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Pending sync',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('On hand'),
                        Text(
                          status(item),
                          style: TextStyle(color: statusColor(item)),
                        ),
                      ],
                    ),
                    Text(
                      quantity(item.quantityOnHand, item.unit),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    LinearProgressIndicator(
                      value: item.reorderLevel == 0
                          ? 1
                          : (item.quantityOnHand / item.reorderLevel)
                                .clamp(0, 1)
                                .toDouble(),
                      color: statusColor(item),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Reorder point ${quantity(item.reorderLevel, item.unit)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Adjust stock',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => adjustment -= step),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${adjustment >= 0 ? '+' : ''}${quantity(adjustment, item.unit)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: () => setState(() => adjustment += step),
                      icon: const Icon(Icons.add_circle),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            StreamBuilder<List<StockMovement>>(
              stream: inventory.watchItemMovements(item.id),
              builder: (context, movements) {
                if (!movements.hasData) return const LinearProgressIndicator();
                final entries = movements.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recent movement',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (entries.isEmpty) const Text('No movements yet'),
                    for (final movement in entries.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          '${movement.type == StockMovementType.stockIn ? '+' : '-'}${quantity(movement.quantity, item.unit)} ${movement.reason}',
                        ),
                        subtitle: Text(
                          movement.createdAt
                              .toDate()
                              .toLocal()
                              .toString()
                              .substring(0, 16),
                        ),
                      ),
                    StreamBuilder<List<FermentationBatch>>(
                      stream: inventory.watchAllBatches(),
                      builder: (context, batches) {
                        final movementIds = entries
                            .map((movement) => movement.id)
                            .toSet();
                        final linked =
                            batches.data
                                ?.where(
                                  (batch) => movementIds.contains(
                                    batch.stockMovementId,
                                  ),
                                )
                                .toList() ??
                            [];
                        return linked.isEmpty
                            ? const SizedBox.shrink()
                            : Text('Last batch ${linked.first.id}');
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => open(
                      context,
                      MovementScreen(
                        item: item,
                        type: StockMovementType.stockIn,
                      ),
                    ),
                    child: const Text('Receive'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: saving || adjustment == 0
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              await inventory.recordMovement(
                                item: item,
                                userId: uid,
                                type: adjustment > 0
                                    ? StockMovementType.stockIn
                                    : StockMovementType.stockOut,
                                quantity: adjustment.abs(),
                                reason: 'Manual adjustment',
                              );
                              if (context.mounted) {
                                setState(() => adjustment = 0);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Adjustment saved'),
                                  ),
                                );
                              }
                            } catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$error')),
                                );
                              }
                            }
                            if (mounted) setState(() => saving = false);
                          },
                    child: const Text('Save adjustment'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class SelectItemScreen extends StatelessWidget {
  const SelectItemScreen({
    super.key,
    required this.title,
    required this.action,
  });
  final String title;
  final String action;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: CatalogList(
      onSelected: (item) => open(
        context,
        action == 'count'
            ? CountScreen(item: item)
            : MovementScreen(
                item: item,
                type: action == 'receive'
                    ? StockMovementType.stockIn
                    : StockMovementType.stockOut,
              ),
      ),
    ),
  );
}

class MovementScreen extends StatefulWidget {
  const MovementScreen({super.key, required this.item, required this.type});
  final InventoryItem item;
  final StockMovementType type;
  @override
  State<MovementScreen> createState() => _MovementScreenState();
}

class _MovementScreenState extends State<MovementScreen> {
  final amount = TextEditingController();
  final reason = TextEditingController();
  bool saving = false;
  @override
  void dispose() {
    amount.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.type == StockMovementType.stockIn ? 'Receive' : 'Dispatch',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.item.name, style: Theme.of(context).textTheme.titleLarge),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('inventoryItems')
              .doc(widget.item.id)
              .snapshots(includeMetadataChanges: true),
          builder: (context, state) =>
              state.data?.metadata.hasPendingWrites == true
              ? const Text(
                  'Pending sync',
                  style: TextStyle(color: AppColors.warning),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                'Quantity (${widget.item.unit == InventoryUnit.g ? 'kg' : 'pcs'})',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: reason,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final entered = num.tryParse(amount.text.trim());
                  final count = widget.item.unit == InventoryUnit.g
                      ? entered == null
                            ? null
                            : entered * 1000
                      : entered;
                  if (count == null ||
                      count <= 0 ||
                      count != count.round() ||
                      reason.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter a valid quantity and reason.'),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    await inventory.recordMovement(
                      item: widget.item,
                      userId: uid,
                      type: widget.type,
                      quantity: count.round(),
                      reason: reason.text,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Movement saved')),
                      );
                      Navigator.pop(context);
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Save movement'),
        ),
      ],
    ),
  );
}

class CountScreen extends StatefulWidget {
  const CountScreen({super.key, required this.item});
  final InventoryItem item;
  @override
  State<CountScreen> createState() => _CountScreenState();
}

class _CountScreenState extends State<CountScreen> {
  final amount = TextEditingController();
  bool saving = false;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Physical count')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.item.name),
        Text(
          'Current ${quantity(widget.item.quantityOnHand, widget.item.unit)}',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                'Counted quantity (${widget.item.unit == InventoryUnit.g ? 'kg' : 'pcs'})',
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final entered = num.tryParse(amount.text.trim());
                  final count = widget.item.unit == InventoryUnit.g
                      ? entered == null
                            ? null
                            : entered * 1000
                      : entered;
                  if (count == null || count < 0 || count != count.round()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enter a valid count.')),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    await inventory.reconcileCount(
                      item: widget.item,
                      userId: uid,
                      countedQuantity: count.round(),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Count reconciled')),
                      );
                      Navigator.pop(context);
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Reconcile count'),
        ),
      ],
    ),
  );
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final code = TextEditingController();
  bool opening = false;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> openCode(String value) async {
    if (opening || value.trim().isEmpty) return;
    setState(() => opening = true);
    try {
      final item = await inventory.getInventoryItem(value.trim());
      if (!mounted) return;
      if (item == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Item code not found')));
      } else {
        open(context, ItemScreen(id: item.id));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
    if (mounted) setState(() => opening = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan item')),
    body: Column(
      children: [
        Expanded(
          child: MobileScanner(
            onDetect: (capture) {
              final value = capture.barcodes.firstOrNull?.rawValue;
              if (value != null) openCode(value);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: code,
                  decoration: const InputDecoration(
                    labelText: 'Enter item code',
                  ),
                ),
              ),
              IconButton(
                onPressed: () => openCode(code.text),
                icon: const Icon(Icons.arrow_forward),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

String weightComparison(int variance) {
  if (variance == 0) return 'Weights match';
  final kind = variance < 0 ? 'Shortage' : 'Excess';
  return '$kind: ${quantity(variance.abs(), InventoryUnit.g)}';
}

class BatchScreen extends StatelessWidget {
  const BatchScreen({
    super.key,
    this.activeOnly = false,
    this.discrepancies = false,
  });

  final bool activeOnly;
  final bool discrepancies;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(discrepancies ? 'Discrepancies' : activeOnly ? 'Fermenting' : 'Batches'),
      actions: [
        if (!discrepancies)
          IconButton(
            tooltip: 'Discrepancy reports',
            icon: const Icon(Icons.report_problem_outlined),
            onPressed: () => open(context, const BatchScreen(discrepancies: true)),
          ),
      ],
    ),
    floatingActionButton: discrepancies ? null : FloatingActionButton.extended(
      onPressed: () => open(context, const StartBatchScreen()),
      label: const Text('Start batch'),
      icon: const Icon(Icons.add),
    ),
    body: StreamBuilder<List<FermentationBatch>>(
      stream: inventory.watchAllBatches(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final batches = snapshot.data!
            .where((batch) => !discrepancies || (batch.varianceG ?? 0) != 0)
            .where(
              (batch) =>
                  !activeOnly || batch.status == FermentationStatus.fermenting,
            )
            .toList();
        if (batches.isEmpty) {
          return Center(child: Text(discrepancies ? 'No discrepancies' : 'No batches yet'));
        }
        return ListView(
          children: [
            for (final batch in batches)
              ListTile(
                title: Text(batch.purchaseRef ?? batch.id),
                subtitle: Text(
                  [
                    'Started: ${batch.startedAt.toDate().toLocal().toString().substring(0, 16)}',
                    if (batch.supplier != null) '${batch.supplier} · Box ${batch.boxNumber}',
                    '${quantity(batch.wetWeightG, InventoryUnit.g)} received · ${batch.status.wireValue}',
                    if (batch.purchaseWeightG case final purchased?) 'Receipt: ${quantity(purchased, InventoryUnit.g)}',
                    if (batch.varianceG case final variance?)
                      weightComparison(variance),
                  ].join('\n'),
                ),
                trailing: batch.status == FermentationStatus.fermenting
                    ? const Icon(Icons.chevron_right)
                    : null,
                onTap: batch.status == FermentationStatus.fermenting
                    ? () => open(context, CompleteBatchScreen(batch: batch))
                    : null,
              ),
          ],
        );
      },
    ),
  );
}

class StartBatchScreen extends StatefulWidget {
  const StartBatchScreen({super.key});
  @override
  State<StartBatchScreen> createState() => _StartBatchScreenState();
}

class _StartBatchScreenState extends State<StartBatchScreen> {
  final supplier = TextEditingController();
  final purchase = TextEditingController();
  final box = TextEditingController();
  final expected = TextEditingController();
  int? grams(String text) {
    if (!RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(text.trim())) return null;
    final parts = text.trim().split('.');
    final fraction = parts.length == 1 ? '000' : parts.last.padRight(3, '0');
    return int.tryParse('${parts.first}$fraction');
  }

  final weight = TextEditingController();
  final hours = TextEditingController();
  bool saving = false;
  @override
  void dispose() {
    supplier.dispose();
    purchase.dispose();
    box.dispose();
    expected.dispose();
    weight.dispose();
    hours.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Start fermentation')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (controller, label) in [
          (supplier, 'Supplier'),
          (purchase, 'Purchase receipt reference'),
          (box, 'Fermentation box number'),
        ])
          TextField(
            controller: controller,
            enabled: !saving,
            maxLength: 120,
            decoration: InputDecoration(labelText: label),
          ),
        for (final (controller, label) in [
          (expected, 'Weight on purchase receipt (kg)'),
          (weight, 'Wet weight (kg)'),
        ])
          TextField(
            controller: controller,
            enabled: !saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: label),
            onChanged: (_) => setState(() {}),
          ),
        if (grams(expected.text) case final purchased?)
          if (grams(weight.text) case final received?)
            if (purchased > 0 && received > 0)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(weightComparison(received - purchased)),
              ),
        const SizedBox(height: 12),
        TextField(
          controller: hours,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Duration (hours)'),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final received = grams(weight.text);
                  final purchased = grams(expected.text);
                  final duration = int.tryParse(hours.text) ?? 0;
                  final missingDetails = [supplier, purchase, box]
                      .any((field) => field.text.trim().isEmpty);
                  if (received == null || received <= 0 ||
                      purchased == null || purchased <= 0 ||
                      duration <= 0 || missingDetails) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter supplier, receipt, box, positive weights and duration.'),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    await inventory.startBatch(
                      userId: uid,
                      supplier: supplier.text,
                      purchaseRef: purchase.text,
                      boxNumber: box.text,
                      purchaseWeightG: purchased,
                      wetWeightG: received,
                      durationHours: duration,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Start batch'),
        ),
      ],
    ),
  );
}

class CompleteBatchScreen extends StatefulWidget {
  const CompleteBatchScreen({super.key, required this.batch});
  final FermentationBatch batch;
  @override
  State<CompleteBatchScreen> createState() => _CompleteBatchScreenState();
}

class _CompleteBatchScreenState extends State<CompleteBatchScreen> {
  final weight = TextEditingController();
  String? destinationId;
  bool saving = false;
  @override
  void dispose() {
    weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.batch.id)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Wet weight ${quantity(widget.batch.wetWeightG, InventoryUnit.g)}',
        ),
        Text('Ends ${widget.batch.endsAt.toDate().toLocal()}'),
        const SizedBox(height: 12),
        StreamBuilder<List<InventoryItem>>(
          stream: inventory.watchCatalog(),
          builder: (context, snapshot) {
            final items =
                snapshot.data
                    ?.where(
                      (item) =>
                          item.category == InventoryCategory.bean &&
                          item.variant == InventoryVariant.fermented &&
                          item.unit == InventoryUnit.g,
                    )
                    .toList() ??
                [];
            return DropdownButtonFormField<String>(
              initialValue: items.any((item) => item.id == destinationId)
                  ? destinationId
                  : null,
              decoration: const InputDecoration(
                labelText: 'Fermented bean item',
              ),
              items: [
                for (final item in items)
                  DropdownMenuItem(value: item.id, child: Text(item.name)),
              ],
              onChanged: (value) => setState(() => destinationId = value),
            );
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: weight,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Final weight (kg)'),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final grams = (double.tryParse(weight.text) ?? 0) * 1000;
                  if (destinationId == null ||
                      grams <= 0 ||
                      grams != grams.round()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Select an item and valid final weight.'),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    final destination = await inventory.getInventoryItem(
                      destinationId!,
                    );
                    if (destination == null) {
                      throw StateError('Destination item no longer exists.');
                    }
                    await inventory.completeBatch(
                      batchId: widget.batch.id,
                      destination: destination,
                      userId: uid,
                      finalWeightG: grams.round(),
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Complete batch'),
        ),
      ],
    ),
  );
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Stock report')),
    body: StreamBuilder<List<InventoryItem>>(
      stream: inventory.watchCatalog(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load report: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        final grams = items
            .where((item) => item.unit == InventoryUnit.g)
            .fold<int>(0, (total, item) => total + item.quantityOnHand);
        final pieces = items
            .where((item) => item.unit == InventoryUnit.pcs)
            .fold<int>(0, (total, item) => total + item.quantityOnHand);
        return ListView(
          children: [
            ListTile(
              title: const Text('Items'),
              trailing: Text('${items.length}'),
            ),
            ListTile(
              title: const Text('Weight'),
              trailing: Text(quantity(grams, InventoryUnit.g)),
            ),
            ListTile(
              title: const Text('Pieces'),
              trailing: Text(quantity(pieces, InventoryUnit.pcs)),
            ),
            for (final label in ['In stock', 'Low', 'Out'])
              ListTile(
                title: Text(label),
                trailing: Text(
                  '${items.where((item) => status(item) == label).length}',
                ),
              ),
          ],
        );
      },
    ),
  );
}

class InventorySettingsScreen extends StatelessWidget {
  const InventorySettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Inventory settings')),
    body: FutureBuilder(
      future: users.getUser(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load settings: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.role != UserRole.admin) {
          return const Center(child: Text('Admin access required'));
        }
        return Column(
          children: [
            ListTile(
              title: const Text('Add item'),
              trailing: const Icon(Icons.add),
              onTap: () => open(context, const AddItemScreen()),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Choose an item to edit its reorder point'),
            ),
            Expanded(
              child: CatalogList(
                onSelected: (item) => open(context, ReorderScreen(item: item)),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});
  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final code = TextEditingController();
  final name = TextEditingController();
  final reorder = TextEditingController();
  InventoryCategory category = InventoryCategory.bean;
  InventoryVariant variant = InventoryVariant.dried;
  InventoryUnit unit = InventoryUnit.g;
  bool saving = false;
  @override
  void dispose() {
    code.dispose();
    name.dispose();
    reorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add item')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: code,
          decoration: const InputDecoration(labelText: 'Item code'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<InventoryCategory>(
          initialValue: category,
          decoration: const InputDecoration(labelText: 'Category'),
          items: [
            for (final value in InventoryCategory.values)
              DropdownMenuItem(value: value, child: Text(value.wireValue)),
          ],
          onChanged: (value) => setState(() => category = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<InventoryVariant>(
          initialValue: variant,
          decoration: const InputDecoration(labelText: 'Variant'),
          items: [
            for (final value in InventoryVariant.values)
              DropdownMenuItem(value: value, child: Text(value.wireValue)),
          ],
          onChanged: (value) => setState(() => variant = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<InventoryUnit>(
          initialValue: unit,
          decoration: const InputDecoration(labelText: 'Unit'),
          items: [
            for (final value in InventoryUnit.values)
              DropdownMenuItem(value: value, child: Text(value.wireValue)),
          ],
          onChanged: (value) => setState(() => unit = value!),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: reorder,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                'Reorder point (${unit == InventoryUnit.g ? 'kg' : 'pcs'})',
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final raw = num.tryParse(reorder.text.trim());
                  final level = unit == InventoryUnit.g
                      ? raw == null
                            ? null
                            : raw * 1000
                      : raw;
                  final id = code.text.trim();
                  if (id.isEmpty ||
                      id.contains('/') ||
                      name.text.trim().isEmpty ||
                      level == null ||
                      level < 0 ||
                      level != level.round()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Enter a valid code, name and reorder point.',
                        ),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    await inventory.createItem(
                      InventoryItem(
                        id: id,
                        name: name.text.trim(),
                        category: category,
                        variant: variant,
                        unit: unit,
                        quantityOnHand: 0,
                        reorderLevel: level.round(),
                      ),
                      userId: uid,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Create item'),
        ),
      ],
    ),
  );
}

class ReorderScreen extends StatefulWidget {
  const ReorderScreen({super.key, required this.item});
  final InventoryItem item;
  @override
  State<ReorderScreen> createState() => _ReorderScreenState();
}

class _ReorderScreenState extends State<ReorderScreen> {
  final level = TextEditingController();
  bool saving = false;
  @override
  void dispose() {
    level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.item.name)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Current reorder point ${quantity(widget.item.reorderLevel, widget.item.unit)}',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: level,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                'New reorder point (${widget.item.unit == InventoryUnit.g ? 'kg' : 'pcs'})',
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final raw = num.tryParse(level.text.trim());
                  final amount = widget.item.unit == InventoryUnit.g
                      ? raw == null
                            ? null
                            : raw * 1000
                      : raw;
                  if (amount == null ||
                      amount < 0 ||
                      amount != amount.round()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter a valid reorder point.'),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    await inventory.updateReorderLevel(
                      widget.item.id,
                      amount.round(),
                      itemName: widget.item.name,
                      userId: uid,
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                  if (mounted) setState(() => saving = false);
                },
          child: const Text('Save reorder point'),
        ),
      ],
    ),
  );
}
