import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/app_spacing.dart';
import '../../../core/widgets/inventory_stock_card.dart';
import '../../../core/widgets/inventory_batch_card.dart';
import '../../../core/widgets/inventory_quantity_field.dart';
import '../../../core/staff_session.dart';
import '../../../data/inventory_repository.dart';
import '../../../data/users_repository.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/stock_movement.dart';
import '../inventory_providers.dart';
import 'inventory_workflows_screen.dart';

final inventory = InventoryRepository(FirebaseFirestore.instance);
final users = UsersRepository(FirebaseFirestore.instance);
String get uid => FirebaseAuth.instance.currentUser!.uid;
String quantity(int value, InventoryUnit unit) => unit == InventoryUnit.g
    ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 3)} kg'
    : '$value pcs';
int? oneDecimalKgToGrams(String raw) {
  final value = raw.trim();
  if (!RegExp(r'^\d+(?:\.\d)?$').hasMatch(value)) return null;
  final parts = value.split('.');
  final whole = int.tryParse(parts.first);
  if (whole == null) return null;
  return whole * 1000 + (parts.length == 2 ? int.parse(parts[1]) * 100 : 0);
}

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
void openInventorySheet(BuildContext context, Widget form) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.9,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: form,
        ),
      ),
    );

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key, this.catalog, this.batches});
  final Stream<List<InventoryItem>>? catalog;
  final Stream<List<FermentationBatch>>? batches;
  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String search = '';
  InventoryCategory? category;
  late final Timer clockTimer;

  @override
  void initState() {
    super.initState();
    clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clockTimer.cancel();
    super.dispose();
  }

  void openItemActions(InventoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: AppSpacing.inset,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.name, style: Theme.of(context).textTheme.titleLarge),
              ListTile(
                title: const Text('Stock in'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  open(
                    context,
                    MovementScreen(item: item, type: StockMovementType.stockIn),
                  );
                },
              ),
              ListTile(
                title: const Text('Stock out'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  open(
                    context,
                    MovementScreen(
                      item: item,
                      type: StockMovementType.stockOut,
                    ),
                  );
                },
              ),
              ListTile(
                title: const Text('View item'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  open(context, ItemScreen(id: item.id));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coOpName =
        ref.watch(staffProvider).value?.displayCoOpName ??
        'San Pedro Cacao Co-op';
    const groups = [
      (
        'BEANS',
        [
          ('Stock', Icons.inventory_2_outlined),
          ('Batches', Icons.layers_outlined),
          ('Scan', Icons.qr_code_scanner),
        ],
      ),
      (
        'PROCESSING',
        [
          ('Fermenting', Icons.science_outlined),
          ('Drying', Icons.wb_sunny_outlined),
          ('Bagging', Icons.shopping_bag_outlined),
        ],
      ),
      (
        'MOVEMENT',
        [
          ('Receive', Icons.south_rounded),
          ('Dispatch', Icons.north_rounded),
          ('Storage', Icons.warehouse_outlined),
        ],
      ),
      (
        'RECORDS',
        [
          ('Counts', Icons.fact_check_outlined),
          ('Reports', Icons.bar_chart_rounded),
          ('Settings', Icons.tune_rounded),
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
        case 'Drying':
          open(context, DryingRunsScreen(repository: inventory, userId: uid));
        case 'Bagging':
          open(
            context,
            ProductionRunsScreen(repository: inventory, userId: uid),
          );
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
            CountHistoryScreen(
              repository: inventory,
              onNewCount: () => open(
                context,
                const SelectItemScreen(title: 'Count stock', action: 'count'),
              ),
            ),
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
              padding: AppSpacing.inset,
              children: [
                StreamBuilder<List<InventoryItem>>(
                  stream: widget.catalog ?? inventory.watchCatalog(),
                  builder: (context, stock) {
                    if (stock.hasError) {
                      return Text('Could not load stock: ${stock.error}');
                    }
                    if (!stock.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = stock.data!;
                    final low = items
                        .where(
                          (item) => item.quantityOnHand <= item.reorderLevel,
                        )
                        .length;
                    final visible = items
                        .where(
                          (item) =>
                              (category == null || item.category == category) &&
                              item.name.toLowerCase().contains(search),
                        )
                        .toList();
                    visible.sort((a, b) {
                      int rank(InventoryItem item) => item.quantityOnHand == 0
                          ? 0
                          : item.quantityOnHand <= item.reorderLevel
                          ? 1
                          : 2;
                      return rank(a).compareTo(rank(b));
                    });
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StreamBuilder<List<FermentationBatch>>(
                          stream:
                              widget.batches ?? inventory.watchActiveBatches(),
                          builder: (context, batches) {
                            if (batches.hasError) {
                              return Text(
                                'Could not load batches: ${batches.error}',
                              );
                            }
                            if (!batches.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final active =
                                batches.data ?? const <FermentationBatch>[];
                            final ready = active
                                .where(
                                  (batch) => !batch.endsAt.toDate().isAfter(
                                    DateTime.now(),
                                  ),
                                )
                                .length;
                            return Wrap(
                              spacing: AppSpacing.small,
                              children: [
                                ActionChip(
                                  label: Text('$low Low or out'),
                                  onPressed: () => open(
                                    context,
                                    const StockScreen(
                                      initialFilter: 'Low or out',
                                    ),
                                  ),
                                ),
                                ActionChip(
                                  label: Text('${active.length} Fermenting'),
                                  onPressed: () => open(
                                    context,
                                    const BatchScreen(activeOnly: true),
                                  ),
                                ),
                                ActionChip(
                                  label: Text('$ready Ready'),
                                  onPressed: () => open(
                                    context,
                                    const BatchScreen(
                                      activeOnly: true,
                                      readyOnly: true,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        AppSpacing.smallGap,
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Search stock',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (value) => setState(
                            () => search = value.toLowerCase().trim(),
                          ),
                        ),
                        Wrap(
                          spacing: AppSpacing.small,
                          children: [
                            for (final choice in <InventoryCategory?>[
                              null,
                              ...InventoryCategory.values,
                            ])
                              ChoiceChip(
                                label: Text(choice?.name ?? 'All'),
                                selected: category == choice,
                                onSelected: (_) =>
                                    setState(() => category = choice),
                              ),
                          ],
                        ),
                        for (final group in InventoryCategory.values) ...[
                          if (visible.any(
                            (item) => item.category == group,
                          )) ...[
                            Text(
                              group.name[0].toUpperCase() +
                                  group.name.substring(1),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            AppSpacing.smallGap,
                            for (final item in visible.where(
                              (item) => item.category == group,
                            )) ...[
                              InventoryStockCard(
                                item: item,
                                onTap: () => openItemActions(item),
                              ),
                              AppSpacing.smallGap,
                            ],
                          ],
                        ],
                        if (visible.isEmpty) ...[
                          Text(
                            items.isEmpty
                                ? 'No stock items yet'
                                : 'No matching stock items',
                          ),
                          if (items.isEmpty)
                            TextButton(
                              onPressed: () =>
                                  open(context, const AddItemScreen()),
                              child: const Text('Add an item'),
                            ),
                        ],
                        AppSpacing.gap,
                        FilledButton(
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            builder: (sheetContext) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final action in [
                                    'Stock in',
                                    'Stock out',
                                    'Start fermentation',
                                    'Count stock',
                                  ])
                                    ListTile(
                                      title: Text(action),
                                      onTap: () {
                                        Navigator.pop(sheetContext);
                                        if (action == 'Start fermentation') {
                                          openInventorySheet(
                                            context,
                                            const StartBatchScreen(),
                                          );
                                        } else {
                                          open(
                                            context,
                                            SelectItemScreen(
                                              title: action,
                                              action: action == 'Stock in'
                                                  ? 'receive'
                                                  : action == 'Stock out'
                                                  ? 'dispatch'
                                                  : 'count',
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                          child: const Text('Manage stock'),
                        ),
                        AppSpacing.gap,
                      ],
                    );
                  },
                ),
                for (final group in groups) ...[
                  Text(group.$1, style: Theme.of(context).textTheme.titleLarge),
                  Wrap(
                    spacing: AppSpacing.small,
                    children: [
                      for (final tile in group.$2)
                        ActionChip(
                          avatar: Icon(
                            tile.$2,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          label: Text(tile.$1),
                          onPressed: () => select(tile.$1),
                        ),
                    ],
                  ),
                  AppSpacing.smallGap,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogList extends StatefulWidget {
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
  State<CatalogList> createState() => _CatalogListState();
}

class _CatalogListState extends State<CatalogList> {
  Future<({List<InventoryItem> items, bool cached})>? allPages;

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
      if (allPages != null) {
        return FutureBuilder(
          future: allPages,
          builder: (context, pages) {
            if (pages.hasError) {
              return Center(
                child: Text('Could not load more stock: ${pages.error}'),
              );
            }
            if (!pages.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final current = {
              for (final item in pages.data!.items) item.id: item,
            };
            for (final item in snapshot.data!) {
              current[item.id] = item;
            }
            return _list(context, current.values.toList(), false);
          },
        );
      }
      return _list(context, snapshot.data!, snapshot.data!.length == 50);
    },
  );

  Widget _list(BuildContext context, List<InventoryItem> source, bool more) {
    final items = source
        .where(
          (item) =>
              (item.name.toLowerCase().contains(widget.search) ||
                  item.id.toLowerCase().contains(widget.search)) &&
              (widget.filter == 'All' ||
                  status(item) == widget.filter ||
                  (widget.filter == 'Low or out' &&
                      status(item) != 'In stock')),
        )
        .toList();
    if (items.isEmpty && !more) {
      return const Center(child: Text('No matching items'));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      itemCount: items.length + (more ? 1 : 0),
      separatorBuilder: (_, _) =>
          const Divider(height: 1, thickness: 1, color: Color(0xFFD0D0D0)),
      itemBuilder: (context, index) {
        if (index == items.length) {
          return TextButton(
            onPressed: () => setState(() => allPages = inventory.loadCatalog()),
            child: const Text('Load more items'),
          );
        }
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
          onTap: () => widget.onSelected(item),
        );
      },
    );
  }
}

class StockScreen extends StatefulWidget {
  const StockScreen({super.key, this.initialFilter = 'All'});
  final String initialFilter;
  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  String search = '';
  late String filter = widget.initialFilter;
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
              for (final choice in ['All', 'Low or out', 'Low', 'Out'])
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
  final Map<String, Future<FermentationBatch?>> _linkedBatches = {};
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
            StreamBuilder<({InventoryItem? item, bool pending})>(
              stream: inventory.watchItemState(item.id),
              builder: (context, writeState) => writeState.data?.pending == true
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
                    for (final movement in entries)
                      FutureBuilder<FermentationBatch?>(
                        future:
                            movement.fermentationBatchId != null ||
                                movement.reason.startsWith(
                                  'Fermentation batch ',
                                )
                            ? _linkedBatches.putIfAbsent(
                                movement.fermentationBatchId ??
                                    movement.reason.substring(
                                      'Fermentation batch '.length,
                                    ),
                                () => inventory.getFermentationBatch(
                                  movement.fermentationBatchId ??
                                      movement.reason.substring(
                                        'Fermentation batch '.length,
                                      ),
                                ),
                              )
                            : Future.value(null),
                        builder: (context, linked) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(
                            '${movement.type == StockMovementType.stockIn ? '+' : '-'}${quantity(movement.quantity, item.unit)} ${movement.fermentationBatchId != null || movement.reason.startsWith('Fermentation batch ')
                                ? linked.data == null
                                      ? 'Fermentation batch details unavailable'
                                      : 'From batch ${linked.data!.displayCode}'
                                : movement.reason}',
                          ),
                          subtitle: Text(
                            linked.data == null
                                ? movement.createdAt
                                      .toDate()
                                      .toLocal()
                                      .toString()
                                      .substring(0, 16)
                                : '${linked.data!.stageAt(DateTime.now())} · ${quantity(linked.data!.displayWeightG, InventoryUnit.g)} · ${linked.data!.startedAt.toDate().toLocal().toString().substring(0, 10)}',
                          ),
                        ),
                      ),
                    TextButton(
                      onPressed: () =>
                          open(context, MovementHistoryScreen(item: item)),
                      child: const Text('View all movements'),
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
                              final movementId = await inventory.recordMovement(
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
                                final messenger = ScaffoldMessenger.of(context);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Text('Adjustment saved'),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      onPressed: () async {
                                        try {
                                          await inventory.reverseMovement(
                                            movementId,
                                            uid,
                                          );
                                        } catch (error) {
                                          messenger.showSnackBar(
                                            SnackBar(content: Text('$error')),
                                          );
                                        }
                                      },
                                    ),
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

class MovementHistoryScreen extends StatefulWidget {
  const MovementHistoryScreen({super.key, required this.item});
  final InventoryItem item;

  @override
  State<MovementHistoryScreen> createState() => _MovementHistoryScreenState();
}

class _MovementHistoryScreenState extends State<MovementHistoryScreen> {
  StockMovementType? filter;
  final entries = <StockMovement>[];
  final Map<String, Future<FermentationBatch?>> batches = {};
  final Map<String, Future<String>> names = {};
  bool loading = false;
  bool more = true;
  int generation = 0;

  String? linkedBatchId(StockMovement movement) =>
      movement.fermentationBatchId ??
      (movement.reason.startsWith('Fermentation batch ')
          ? movement.reason.substring('Fermentation batch '.length)
          : null);

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading || !more) return;
    final token = generation;
    setState(() => loading = true);
    try {
      final page = await inventory.loadItemMovements(
        widget.item.id,
        type: filter,
        after: entries.isEmpty ? null : entries.last,
      );
      if (!mounted || token != generation) return;
      setState(() {
        entries.addAll(page);
        more = page.length == 20;
      });
    } catch (error) {
      if (mounted && token == generation) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted && token == generation) setState(() => loading = false);
    }
  }

  void select(StockMovementType? value) {
    setState(() {
      filter = value;
      entries.clear();
      more = true;
      loading = false;
      generation++;
    });
    load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.item.name} history')),
    body: ListView(
      padding: AppSpacing.inset,
      children: [
        Wrap(
          spacing: AppSpacing.small,
          children: [
            for (final choice in <StockMovementType?>[
              null,
              StockMovementType.stockIn,
              StockMovementType.stockOut,
            ])
              ChoiceChip(
                label: Text(
                  choice == null
                      ? 'All'
                      : choice == StockMovementType.stockIn
                      ? 'In'
                      : 'Out',
                ),
                selected: filter == choice,
                onSelected: (_) => select(choice),
              ),
          ],
        ),
        if (entries.isEmpty && !loading) const Text('No movements found'),
        for (final movement in entries)
          FutureBuilder<FermentationBatch?>(
            future: linkedBatchId(movement) == null
                ? Future.value(null)
                : batches.putIfAbsent(
                    linkedBatchId(movement)!,
                    () => inventory.getFermentationBatch(
                      linkedBatchId(movement)!,
                    ),
                  ),
            builder: (context, batch) => FutureBuilder<String>(
              future: names.putIfAbsent(movement.userId, () async {
                final user = await users.getUser(movement.userId);
                return user?.name ?? movement.userId;
              }),
              builder: (context, actor) => Card(
                child: ListTile(
                  title: Text(
                    '${movement.type == StockMovementType.stockIn ? '+' : '-'}${quantity(movement.quantity, widget.item.unit)} · ${movement.batchCode ?? batch.data?.displayCode ?? (linkedBatchId(movement) == null ? movement.reason : 'Fermentation batch details unavailable')}',
                  ),
                  subtitle: Text(
                    '${actor.data ?? movement.userId} · ${movement.createdAt.toDate().toLocal().toString().substring(0, 16)}\n${batch.data == null ? movement.reason : '${batch.data!.stageAt(DateTime.now())} · ${quantity(batch.data!.displayWeightG, InventoryUnit.g)} · ${batch.data!.startedAt.toDate().toLocal().toString().substring(0, 10)}'}',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
          ),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (more && !loading)
          TextButton(onPressed: load, child: const Text('Load more')),
      ],
    ),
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
        if (widget.type == StockMovementType.stockOut)
          Text(
            'Available: ${quantity(widget.item.quantityOnHand, widget.item.unit)}',
          ),
        StreamBuilder<({InventoryItem? item, bool pending})>(
          stream: inventory.watchItemState(widget.item.id),
          builder: (context, state) => state.data?.pending == true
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
                  if (widget.type == StockMovementType.stockOut &&
                      count.round() > widget.item.quantityOnHand) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Only ${quantity(widget.item.quantityOnHand, widget.item.unit)} is available.',
                        ),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    final movementId = await inventory.recordMovement(
                      item: widget.item,
                      userId: uid,
                      type: widget.type,
                      quantity: count.round(),
                      reason: reason.text,
                    );
                    if (context.mounted) {
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context);
                      messenger.showSnackBar(
                        SnackBar(
                          content: const Text('Movement saved'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () async {
                              try {
                                await inventory.reverseMovement(
                                  movementId,
                                  uid,
                                );
                              } catch (error) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text('$error')),
                                );
                              }
                            },
                          ),
                        ),
                      );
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

class BatchScreen extends StatefulWidget {
  const BatchScreen({
    super.key,
    this.activeOnly = false,
    this.readyOnly = false,
    this.discrepancies = false,
    this.selectedBatchId,
  });
  final bool activeOnly;
  final bool readyOnly;
  final bool discrepancies;
  final String? selectedBatchId;
  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends State<BatchScreen> {
  Future<List<FermentationBatch>>? allPages;
  late final Timer clockTimer;

  @override
  void initState() {
    super.initState();
    clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.discrepancies
            ? 'Discrepancies'
            : widget.activeOnly
            ? 'Fermenting'
            : 'Batches',
      ),
      actions: [
        if (!widget.discrepancies)
          IconButton(
            tooltip: 'Discrepancy reports',
            icon: const Icon(Icons.report_problem_outlined),
            onPressed: () =>
                open(context, const BatchScreen(discrepancies: true)),
          ),
      ],
    ),
    floatingActionButton: widget.discrepancies
        ? null
        : FloatingActionButton.extended(
            onPressed: () =>
                openInventorySheet(context, const StartBatchScreen()),
            label: const Text('Start batch'),
            icon: const Icon(Icons.add),
          ),
    body: StreamBuilder<List<FermentationBatch>>(
      stream: widget.activeOnly
          ? inventory.watchActiveBatches()
          : inventory.watchAllBatches(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (allPages != null) {
          return FutureBuilder<List<FermentationBatch>>(
            future: allPages,
            builder: (context, pages) {
              if (pages.hasError) {
                return Center(
                  child: Text('Could not load more batches: ${pages.error}'),
                );
              }
              if (!pages.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final current = {
                for (final batch in pages.data!) batch.id: batch,
              };
              for (final batch in snapshot.data!) {
                current[batch.id] = batch;
              }
              return _list(context, current.values.toList(), false);
            },
          );
        }
        return _list(context, snapshot.data!, snapshot.data!.length == 50);
      },
    ),
  );

  Widget _list(
    BuildContext context,
    List<FermentationBatch> source,
    bool more,
  ) {
    final batches = source
        .where((batch) => !widget.discrepancies || (batch.varianceG ?? 0) != 0)
        .where(
          (batch) =>
              !widget.activeOnly ||
              batch.status == FermentationStatus.fermenting,
        )
        .where(
          (batch) =>
              !widget.readyOnly || batch.stageAt(DateTime.now()) == 'Ready',
        )
        .toList();
    if (widget.selectedBatchId != null) {
      batches.sort(
        (a, b) =>
            (b.id == widget.selectedBatchId ? 1 : 0) -
            (a.id == widget.selectedBatchId ? 1 : 0),
      );
    }
    if (batches.isEmpty && !more) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.discrepancies ? 'No discrepancies' : 'No batches yet'),
            TextButton(
              onPressed: () =>
                  openInventorySheet(context, const StartBatchScreen()),
              child: const Text('Start fermentation'),
            ),
          ],
        ),
      );
    }
    return ListView(
      children: [
        for (final batch in batches) ...[
          InventoryBatchCard(
            batch: batch,
            now: DateTime.now(),
            onComplete: () =>
                openInventorySheet(context, CompleteBatchScreen(batch: batch)),
          ),
          AppSpacing.smallGap,
        ],
        if (more)
          TextButton(
            onPressed: () => setState(
              () => allPages = inventory.loadBatches(
                activeOnly: widget.activeOnly,
              ),
            ),
            child: const Text('Load more batches'),
          ),
      ],
    );
  }
}

class StartBatchScreen extends ConsumerStatefulWidget {
  const StartBatchScreen({super.key});
  @override
  ConsumerState<StartBatchScreen> createState() => _StartBatchScreenState();
}

class _StartBatchScreenState extends ConsumerState<StartBatchScreen> {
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
  final hours = TextEditingController(text: '144');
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
        InventoryQuantityField(
          controller: weight,
          label: 'Wet weight (kg)',
          unit: 'kg',
          decimalPlaces: 3,
          onChanged: (_) => setState(() {}),
        ),
        AppSpacing.smallGap,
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
        Wrap(
          spacing: AppSpacing.small,
          children: [
            for (final days in [5, 6, 7])
              ChoiceChip(
                label: Text('$days days'),
                selected: hours.text == '${days * 24}',
                onSelected: (_) => setState(() => hours.text = '${days * 24}'),
              ),
          ],
        ),
        TextField(
          controller: hours,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Duration (hours)'),
          onChanged: (_) => setState(() {}),
        ),
        if (int.tryParse(hours.text) != null)
          Text(
            'Ends ${DateTime.now().add(Duration(hours: int.parse(hours.text))).toLocal().toString().substring(0, 16)}',
          ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final received = grams(weight.text);
                  final purchased = grams(expected.text);
                  final duration = int.tryParse(hours.text) ?? 0;
                  final missingDetails = [
                    supplier,
                    purchase,
                    box,
                  ].any((field) => field.text.trim().isEmpty);
                  if (received == null ||
                      received <= 0 ||
                      purchased == null ||
                      purchased <= 0 ||
                      duration <= 0 ||
                      missingDetails) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Enter supplier, receipt, box, positive weights and duration.',
                        ),
                      ),
                    );
                    return;
                  }
                  setState(() => saving = true);
                  try {
                    final startedAt = DateTime.now();
                    final batchCode = await ref
                        .read(batchCodesProvider)
                        .next(startedAt: startedAt);
                    await inventory.startBatch(
                      userId: uid,
                      supplier: supplier.text,
                      purchaseRef: purchase.text,
                      boxNumber: box.text,
                      purchaseWeightG: purchased,
                      wetWeightG: received,
                      durationHours: duration,
                      startedAt: startedAt,
                      batchCode: batchCode,
                      scheduleNotification: (id, endsAt) async {
                        try {
                          await ref
                              .read(fermentationNotificationsProvider)
                              .schedule(id, batchCode, endsAt);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'The reminder could not be scheduled.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                      cancelNotification: ref
                          .read(fermentationNotificationsProvider)
                          .cancel,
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

class CompleteBatchScreen extends ConsumerStatefulWidget {
  const CompleteBatchScreen({super.key, required this.batch});
  final FermentationBatch batch;
  @override
  ConsumerState<CompleteBatchScreen> createState() =>
      _CompleteBatchScreenState();
}

class _CompleteBatchScreenState extends ConsumerState<CompleteBatchScreen> {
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
    appBar: AppBar(title: Text(widget.batch.displayCode)),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StreamBuilder<({FermentationBatch? batch, bool pending})>(
          stream: inventory.watchBatchState(widget.batch.id),
          builder: (context, snapshot) => snapshot.data?.pending == true
              ? const Text(
                  'Pending sync',
                  style: TextStyle(color: AppColors.warning),
                )
              : const SizedBox.shrink(),
        ),
        Text(
          'Wet weight ${quantity(widget.batch.wetWeightG, InventoryUnit.g)}',
        ),
        Text(
          '${widget.batch.stageAt(DateTime.now())} · ${quantity(widget.batch.displayWeightG, InventoryUnit.g)} · ${widget.batch.startedAt.toDate().toLocal().toString().substring(0, 10)}',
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
        InventoryQuantityField(
          controller: weight,
          label: 'Final weight',
          unit: 'kg',
          onChanged: (_) => setState(() {}),
        ),
        if (oneDecimalKgToGrams(weight.text) != null)
          Text(
            'Weight lost ${((widget.batch.wetWeightG - oneDecimalKgToGrams(weight.text)!) / 1000).toStringAsFixed(1)} kg',
          ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: saving
              ? null
              : () async {
                  final grams = oneDecimalKgToGrams(weight.text) ?? 0;
                  if (destinationId == null ||
                      grams <= 0 ||
                      grams > widget.batch.wetWeightG) {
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
                      source: widget.batch,
                      destination: destination,
                      userId: uid,
                      finalWeightG: grams,
                    );
                    try {
                      await ref
                          .read(fermentationNotificationsProvider)
                          .cancel(widget.batch.id);
                    } catch (_) {
                      // Completion is already saved if cancelling a device reminder fails.
                    }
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
            ListTile(
              title: const Text('Remove demo data'),
              subtitle: const Text('Deletes only records marked as demo'),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                    title: const Text('Remove demo data?'),
                    content: const Text(
                      'This removes demo inventory records and their demo history.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                try {
                  final removed = await inventory.removeDemoData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Removed $removed demo records.')),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not remove demo data: $error'),
                      ),
                    );
                  }
                }
              },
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
