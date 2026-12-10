import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/widgets/inventory_quantity_field.dart';
import '../../../data/inventory_repository.dart';
import '../../../models/drying_run.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/stock_count.dart';

Set<String> countedItemsForMonth(List<StockCount> counts, DateTime month) => {
  for (final count in counts)
    if (count.countedAt.toDate().toLocal().year == month.year &&
        count.countedAt.toDate().toLocal().month == month.month)
      count.itemId,
};

class MonthlyCountScreen extends StatelessWidget {
  const MonthlyCountScreen({
    super.key,
    required this.repository,
    required this.onCountItem,
  });

  final InventoryRepository repository;
  final ValueChanged<InventoryItem> onCountItem;

  @override
  Widget build(BuildContext context) {
    final month = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Monthly physical count')),
      body: StreamBuilder<List<InventoryItem>>(
        stream: repository.watchCatalog(),
        builder: (context, catalog) {
          if (catalog.hasError) {
            return Center(
              child: Text('Could not load stock: ${catalog.error}'),
            );
          }
          if (!catalog.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = catalog.data!;
          return StreamBuilder<List<StockCount>>(
            stream: repository.watchMonthlyCounts(month),
            builder: (context, history) {
              if (history.hasError) {
                return Center(
                  child: Text('Could not load counts: ${history.error}'),
                );
              }
              if (!history.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final counted = countedItemsForMonth(history.data!, month);
              final complete =
                  items.isNotEmpty &&
                  items.every((item) => counted.contains(item.id));
              return ListView(
                padding: AppSpacing.inset,
                children: [
                  Text(
                    '${month.year}-${month.month.toString().padLeft(2, '0')} · '
                    '${items.where((item) => counted.contains(item.id)).length} of ${items.length} items counted',
                  ),
                  if (complete) const Text('Month count complete'),
                  for (final item in items)
                    ListTile(
                      title: Text(item.name),
                      subtitle: Text(
                        counted.contains(item.id) ? 'Counted' : 'Count pending',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => onCountItem(item),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

int? _grams(String raw) {
  final value = raw.trim();
  if (!RegExp(r'^\d+(?:\.\d)?$').hasMatch(value)) return null;
  final parts = value.split('.');
  return int.parse(parts[0]) * 1000 +
      (parts.length == 2 ? int.parse(parts[1]) * 100 : 0);
}

String _kg(int grams) => '${(grams / 1000).toStringAsFixed(1)} kg';

class CountHistoryScreen extends StatelessWidget {
  const CountHistoryScreen({
    super.key,
    required this.repository,
    required this.onNewCount,
    required this.onMonthlyCount,
  });
  final InventoryRepository repository;
  final VoidCallback onNewCount;
  final VoidCallback onMonthlyCount;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Stock counts'),
      actions: [
        TextButton(
          onPressed: onMonthlyCount,
          child: const Text('Monthly count'),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: onNewCount,
      icon: const Icon(Icons.add),
      label: const Text('Count stock'),
    ),
    body: StreamBuilder(
      stream: repository.watchStockCounts(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load counts: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final counts = snapshot.data!;
        if (counts.isEmpty) {
          return Center(
            child: TextButton(
              onPressed: onNewCount,
              child: const Text('Count your first item'),
            ),
          );
        }
        return ListView.builder(
          padding: AppSpacing.inset,
          itemCount: counts.length,
          itemBuilder: (context, index) {
            final count = counts[index];
            return FutureBuilder<InventoryItem?>(
              future: repository.getInventoryItem(count.itemId),
              builder: (context, item) {
                final unit = item.data?.unit;
                String amount(int value) => unit == InventoryUnit.g
                    ? _kg(value)
                    : unit == InventoryUnit.pcs
                    ? '$value pcs'
                    : '$value';
                return Card(
                  child: ListTile(
                    title: Text(item.data?.name ?? count.itemId),
                    subtitle: Text(
                      count.countedAt.toDate().toLocal().toString().substring(
                        0,
                        16,
                      ),
                    ),
                    trailing: Text(
                      '${amount(count.countedQuantity)} (${count.difference >= 0 ? '+' : ''}${amount(count.difference)})',
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    ),
  );
}

class ProductionRunsScreen extends StatefulWidget {
  const ProductionRunsScreen({
    super.key,
    required this.repository,
    required this.userId,
  });
  final InventoryRepository repository;
  final String userId;
  @override
  State<ProductionRunsScreen> createState() => _ProductionRunsScreenState();
}

class _ProductionRunsScreenState extends State<ProductionRunsScreen> {
  final beanG = TextEditingController();
  final pouches = TextEditingController();
  final stickers = TextEditingController();
  final tablea = TextEditingController();
  String? beanId, pouchId, stickerId, tableaId;
  bool saving = false;

  @override
  void dispose() {
    beanG.dispose();
    pouches.dispose();
    stickers.dispose();
    tablea.dispose();
    super.dispose();
  }

  Widget picker(
    String label,
    List<InventoryItem> choices,
    String? selected,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: choices.any((item) => item.id == selected) ? selected : null,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in choices)
        DropdownMenuItem(
          value: item.id,
          child: Text(
            '${item.name} · ${item.unit == InventoryUnit.g ? _kg(item.quantityOnHand) : '${item.quantityOnHand} pcs'}',
          ),
        ),
    ],
    onChanged: onChanged,
  );

  Future<void> save(List<InventoryItem> items) async {
    InventoryItem? find(String? id) {
      for (final item in items) {
        if (item.id == id) return item;
      }
      return null;
    }

    final bean = find(beanId),
        pouch = find(pouchId),
        sticker = find(stickerId),
        output = find(tableaId);
    final grams = _grams(beanG.text);
    final pouchCount = int.tryParse(pouches.text);
    final stickerCount = int.tryParse(stickers.text);
    final outputCount = int.tryParse(tablea.text);
    if (bean == null ||
        pouch == null ||
        sticker == null ||
        output == null ||
        grams == null ||
        pouchCount == null ||
        stickerCount == null ||
        outputCount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select all items and enter valid quantities.'),
        ),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await widget.repository.recordProductionRun(
        userId: widget.userId,
        beans: bean,
        beansG: grams,
        pouches: pouch,
        pouchCount: pouchCount,
        stickers: sticker,
        stickerCount: stickerCount,
        tablea: output,
        tableaCount: outputCount,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Production run saved')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Production runs')),
    body: StreamBuilder<List<InventoryItem>>(
      stream: widget.repository.watchCatalog(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load stock: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        return ListView(
          padding: AppSpacing.inset,
          children: [
            Text(
              'New production run',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            AppSpacing.smallGap,
            picker(
              'Dried beans',
              items
                  .where(
                    (item) =>
                        item.variant == InventoryVariant.dried &&
                        item.category == InventoryCategory.bean,
                  )
                  .toList(),
              beanId,
              (value) => setState(() => beanId = value),
            ),
            InventoryQuantityField(
              controller: beanG,
              label: 'Beans consumed',
              unit: 'kg',
            ),
            AppSpacing.smallGap,
            picker(
              'Pouches',
              items
                  .where((item) => item.variant == InventoryVariant.pouch)
                  .toList(),
              pouchId,
              (value) => setState(() => pouchId = value),
            ),
            InventoryQuantityField(
              controller: pouches,
              label: 'Pouches consumed',
              unit: 'pcs',
            ),
            AppSpacing.smallGap,
            picker(
              'Stickers',
              items
                  .where((item) => item.variant == InventoryVariant.sticker)
                  .toList(),
              stickerId,
              (value) => setState(() => stickerId = value),
            ),
            InventoryQuantityField(
              controller: stickers,
              label: 'Stickers consumed',
              unit: 'pcs',
            ),
            AppSpacing.smallGap,
            picker(
              'Finished tablea',
              items
                  .where(
                    (item) =>
                        item.category == InventoryCategory.tablea &&
                        item.unit == InventoryUnit.pcs,
                  )
                  .toList(),
              tableaId,
              (value) => setState(() => tableaId = value),
            ),
            InventoryQuantityField(
              controller: tablea,
              label: 'Pieces produced',
              unit: 'pcs',
            ),
            AppSpacing.gap,
            FilledButton(
              onPressed: saving ? null : () => save(items),
              child: const Text('Save production run'),
            ),
            AppSpacing.gap,
            Text('Recent runs', style: Theme.of(context).textTheme.titleLarge),
            StreamBuilder(
              stream: widget.repository.watchProductionRuns(),
              builder: (context, runs) {
                if (runs.hasError) {
                  return Text('Could not load runs: ${runs.error}');
                }
                if (!runs.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (runs.data!.isEmpty) {
                  return const Text('No production runs yet');
                }
                return Column(
                  children: [
                    for (final run in runs.data!)
                      Card(
                        child: ListTile(
                          title: Text(
                            '${run.tableaCount} pieces · ${run.tableaItemId}',
                          ),
                          subtitle: Text(
                            '${_kg(run.driedBeanWeightG)} beans · ${run.createdAt.toDate().toLocal().toString().substring(0, 16)}',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    ),
  );
}

class DryingRunsScreen extends StatefulWidget {
  const DryingRunsScreen({
    super.key,
    required this.repository,
    required this.userId,
  });
  final InventoryRepository repository;
  final String userId;
  @override
  State<DryingRunsScreen> createState() => _DryingRunsScreenState();
}

class _DryingRunsScreenState extends State<DryingRunsScreen> {
  final input = TextEditingController();
  String? fermentedId;
  bool saving = false;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Drying runs')),
    body: StreamBuilder<List<InventoryItem>>(
      stream: widget.repository.watchCatalog(),
      builder: (context, stock) {
        if (stock.hasError) {
          return Center(child: Text('Could not load stock: ${stock.error}'));
        }
        if (!stock.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final fermented = stock.data!
            .where(
              (item) =>
                  item.variant == InventoryVariant.fermented &&
                  item.unit == InventoryUnit.g,
            )
            .toList();
        return ListView(
          padding: AppSpacing.inset,
          children: [
            Text('Start drying', style: Theme.of(context).textTheme.titleLarge),
            DropdownButtonFormField<String>(
              initialValue: fermented.any((item) => item.id == fermentedId)
                  ? fermentedId
                  : null,
              decoration: const InputDecoration(labelText: 'Fermented beans'),
              items: [
                for (final item in fermented)
                  DropdownMenuItem(
                    value: item.id,
                    child: Text(
                      '${item.name} · ${_kg(item.quantityOnHand)} available',
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => fermentedId = value),
            ),
            InventoryQuantityField(
              controller: input,
              label: 'Input weight',
              unit: 'kg',
            ),
            AppSpacing.gap,
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      InventoryItem? selected;
                      for (final item in fermented) {
                        if (item.id == fermentedId) selected = item;
                      }
                      final grams = _grams(input.text);
                      if (selected == null || grams == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Select beans and enter a valid input weight.',
                            ),
                          ),
                        );
                        return;
                      }
                      setState(() => saving = true);
                      try {
                        await widget.repository.startDryingRun(
                          userId: widget.userId,
                          fermented: selected,
                          inputG: grams,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Drying run started')),
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('$error')));
                        }
                      } finally {
                        if (mounted) setState(() => saving = false);
                      }
                    },
              child: const Text('Start drying'),
            ),
            AppSpacing.gap,
            Text(
              'Drying history',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            StreamBuilder<List<DryingRun>>(
              stream: widget.repository.watchDryingRuns(),
              builder: (context, runs) {
                if (runs.hasError) {
                  return Text('Could not load drying runs: ${runs.error}');
                }
                if (!runs.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (runs.data!.isEmpty) return const Text('No drying runs yet');
                return Column(
                  children: [
                    for (final run in runs.data!)
                      Card(
                        child: ListTile(
                          title: Text(
                            '${run.status == DryingStatus.drying ? 'Drying' : 'Done'} · ${_kg(run.inputWeightG)}',
                          ),
                          subtitle: Text(
                            run.status == DryingStatus.done
                                ? 'Output ${_kg(run.outputWeightG!)} · Loss ${_kg(run.weightLossG!)}'
                                : 'Started ${run.startedAt.toDate().toLocal().toString().substring(0, 16)}',
                          ),
                          trailing: run.status == DryingStatus.drying
                              ? TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CompleteDryingScreen(
                                        repository: widget.repository,
                                        userId: widget.userId,
                                        run: run,
                                      ),
                                    ),
                                  ),
                                  child: const Text('Complete'),
                                )
                              : null,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    ),
  );
}

class CompleteDryingScreen extends StatefulWidget {
  const CompleteDryingScreen({
    super.key,
    required this.repository,
    required this.userId,
    required this.run,
  });
  final InventoryRepository repository;
  final String userId;
  final DryingRun run;
  @override
  State<CompleteDryingScreen> createState() => _CompleteDryingScreenState();
}

class _CompleteDryingScreenState extends State<CompleteDryingScreen> {
  final output = TextEditingController();
  String? driedId;
  bool saving = false;
  @override
  void dispose() {
    output.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Complete drying')),
    body: StreamBuilder<List<InventoryItem>>(
      stream: widget.repository.watchCatalog(),
      builder: (context, stock) {
        if (stock.hasError) {
          return Center(child: Text('Could not load stock: ${stock.error}'));
        }
        if (!stock.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = stock.data!;
        final dried = items
            .where(
              (item) =>
                  item.variant == InventoryVariant.dried &&
                  item.unit == InventoryUnit.g,
            )
            .toList();
        InventoryItem? fermented;
        InventoryItem? selectedDried;
        for (final item in items) {
          if (item.id == widget.run.fermentedItemId) fermented = item;
          if (item.id == driedId) selectedDried = item;
        }
        final grams = _grams(output.text);
        return ListView(
          padding: AppSpacing.inset,
          children: [
            Text('Fermented input ${_kg(widget.run.inputWeightG)}'),
            DropdownButtonFormField<String>(
              initialValue: dried.any((item) => item.id == driedId)
                  ? driedId
                  : null,
              decoration: const InputDecoration(labelText: 'Dried bean item'),
              items: [
                for (final item in dried)
                  DropdownMenuItem(value: item.id, child: Text(item.name)),
              ],
              onChanged: (value) => setState(() => driedId = value),
            ),
            InventoryQuantityField(
              controller: output,
              label: 'Dried output',
              unit: 'kg',
              onChanged: (_) => setState(() {}),
            ),
            if (grams != null)
              Text('Weight lost ${_kg(widget.run.inputWeightG - grams)}'),
            AppSpacing.gap,
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (fermented == null ||
                          selectedDried == null ||
                          grams == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Select dried beans and enter an output weight.',
                            ),
                          ),
                        );
                        return;
                      }
                      setState(() => saving = true);
                      try {
                        await widget.repository.completeDryingRun(
                          run: widget.run,
                          fermented: fermented,
                          dried: selectedDried,
                          outputG: grams,
                          userId: widget.userId,
                        );
                        if (context.mounted) Navigator.pop(context);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('$error')));
                        }
                      } finally {
                        if (mounted) setState(() => saving = false);
                      }
                    },
              child: const Text('Complete drying'),
            ),
          ],
        );
      },
    ),
  );
}
