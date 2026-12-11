import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/widgets/inventory_quantity_field.dart';
import '../../../data/inventory_repository.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/production_run.dart';
import '../../../models/requisition.dart';
import '../production_planning.dart';
import '../inventory_palette.dart';
import 'inventory_components.dart';

int? _grams(String raw) {
  final value = double.tryParse(raw.trim());
  if (value == null ||
      value <= 0 ||
      value * 1000 != (value * 1000).roundToDouble()) {
    return null;
  }
  return (value * 1000).round();
}

String _kg(int grams) => '${(grams / 1000).toStringAsFixed(2)} kg';

Future<void> _lightHaptic() async {
  try {
    await HapticFeedback.lightImpact();
  } catch (_) {
    // The write has already succeeded.
  }
}

class ProductionRunsScreen extends StatefulWidget {
  const ProductionRunsScreen({
    super.key,
    required this.repository,
    required this.userId,
    this.catalog,
  });
  final InventoryRepository repository;
  final String userId;
  final Stream<List<InventoryItem>>? catalog;
  @override
  State<ProductionRunsScreen> createState() => _ProductionRunsScreenState();
}

class _ProductionRunsScreenState extends State<ProductionRunsScreen> {
  final amount = TextEditingController();
  late final Stream<List<InventoryItem>> catalog =
      widget.catalog ?? widget.repository.watchCatalog();
  late final Stream<List<Requisition>> requisitions = widget.repository
      .watchRecentRequisitions();
  InventoryVariant? selected;
  int step = 0;
  bool saving = false;
  bool linkRequisition = false;
  String? requisitionId;
  String? requisitionNumber;
  String? createdCode;
  Future<List<SourceLot>>? lots;
  Future<String>? code;
  bool reviewReady = false;
  String? previewCode;

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  InventoryItem? _bean(List<InventoryItem> items, InventoryVariant variant) =>
      items
          .where(
            (i) =>
                i.category == InventoryCategory.bean &&
                i.variant == variant &&
                i.unit == InventoryUnit.g,
          )
          .firstOrNull;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Start production run')),
    body: createdCode != null
        ? _success()
        : StreamBuilder<List<InventoryItem>>(
            stream: catalog,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Could not load beans. Try again.'),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: SkeletonLoader(),
                );
              }
              final items = snapshot.data!;
              selected ??=
                  (_bean(items, InventoryVariant.fermented)?.quantityOnHand ??
                          0) >
                      0
                  ? InventoryVariant.fermented
                  : InventoryVariant.dried;
              final bean = _bean(items, selected!);
              final grams = _grams(amount.text);
              return ListView(
                padding: AppSpacing.inset,
                children: [
                  Text(
                    'Step ${step + 1} of 3 · ${['Beans', 'Amount', 'Review'][step]}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (step == 0) ...[
                    for (final variant in [
                      InventoryVariant.fermented,
                      InventoryVariant.dried,
                    ]) ...[
                      ChoiceCard(
                        icon: Icons.grain,
                        accent: variant == InventoryVariant.fermented
                            ? InventoryPalette.of(context).ft
                            : InventoryPalette.of(context).tb,
                        title: variant == InventoryVariant.fermented
                            ? 'Fermented beans · FT'
                            : 'Dried beans · TB',
                        subtitle:
                            '${_kg(_bean(items, variant)?.quantityOnHand ?? 0)} on ${variant == InventoryVariant.fermented ? 'Fermented Beans Rack' : 'Storage Rack'}',
                        selected: selected == variant,
                        onTap: () => setState(() => selected = variant),
                      ),
                      if (_bean(items, variant) case final stock?)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: StockGauge(
                            quantity: stock.quantityOnHand,
                            reorderPoint: stock.reorderLevel,
                            unit: 'kg',
                          ),
                        ),
                      if ((_bean(items, variant)?.quantityOnHand ?? 0) < 3000)
                        const Padding(
                          padding: EdgeInsets.only(left: 16, bottom: 8),
                          child: Text(
                            'Less than 3 kg ready. You can still use this for an urgent request.',
                          ),
                        ),
                    ],
                    if ((bean?.quantityOnHand ?? 0) < 3000) ...[
                      TextButton(
                        onPressed: () =>
                            setState(() => linkRequisition = !linkRequisition),
                        child: const Text('Link to requisition'),
                      ),
                      if (linkRequisition)
                        StreamBuilder<List<Requisition>>(
                          stream: requisitions,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return const Text(
                                'Could not load requisitions. Try again.',
                              );
                            }
                            if (!snapshot.hasData) {
                              return const SkeletonLoader(lines: 1);
                            }
                            if (snapshot.data!.isEmpty) {
                              return const Text(
                                'No requisitions are available to link.',
                              );
                            }
                            return Column(
                              children: [
                                for (final request in snapshot.data!)
                                  ChoiceCard(
                                    icon: Icons.assignment_outlined,
                                    title: request.requisitionNo,
                                    subtitle: request.status.name,
                                    selected: requisitionId == request.id,
                                    onTap: () => setState(() {
                                      requisitionId = request.id;
                                      requisitionNumber = request.requisitionNo;
                                    }),
                                  ),
                              ],
                            );
                          },
                        ),
                    ],
                    FilledButton(
                      onPressed: bean == null || bean.quantityOnHand <= 0
                          ? null
                          : () => setState(() => step = 1),
                      child: const Text('Continue'),
                    ),
                  ] else if (step == 1) ...[
                    Text(
                      'From ${bean?.name ?? 'rack'} · ${_kg(bean?.quantityOnHand ?? 0)} available',
                    ),
                    InventoryQuantityField(
                      controller: amount,
                      label: 'How many kg?',
                      unit: 'kg',
                      decimalPlaces: 3,
                      onChanged: (_) => setState(() {}),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final (label, value) in [
                          ('3 kg', 3000),
                          ('5 kg', 5000),
                          ('All', bean?.quantityOnHand ?? 0),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            selected: grams == value,
                            onSelected: (_) => setState(
                              () => amount.text = (value / 1000)
                                  .toStringAsFixed(3),
                            ),
                          ),
                      ],
                    ),
                    if (bean != null)
                      StockGauge(
                        quantity: (bean.quantityOnHand - (grams ?? 0)).clamp(
                          0,
                          bean.quantityOnHand,
                        ),
                        reorderPoint: bean.reorderLevel,
                        unit: 'kg',
                      ),
                    if (bean != null && grams != null)
                      Text(
                        '${_kg(bean.quantityOnHand - grams)} will stay on the rack.',
                      ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => setState(() => step = 0),
                          child: const Text('Back'),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed:
                              bean == null ||
                                  grams == null ||
                                  grams > bean.quantityOnHand
                              ? null
                              : () => setState(() {
                                  lots = widget.repository
                                      .previewProductionLots(bean, grams)
                                      .timeout(const Duration(seconds: 20));
                                  code = widget.repository
                                      .suggestProductionCode(
                                        bean.variant,
                                        DateTime.now(),
                                      )
                                      .timeout(const Duration(seconds: 20));
                                  reviewReady = false;
                                  previewCode = null;
                                  Future.wait<Object>([lots!, code!])
                                      .then((values) {
                                        if (mounted) {
                                          setState(() {
                                            previewCode = values[1] as String;
                                            reviewReady = true;
                                          });
                                        }
                                      })
                                      .catchError((Object error) {
                                        debugPrint(
                                          'Inventory production review failed: $error',
                                        );
                                      });
                                  step = 2;
                                }),
                          child: const Text('Review'),
                        ),
                      ],
                    ),
                  ] else ...[
                    FutureBuilder<List<SourceLot>>(
                      future: lots,
                      builder: (context, lotSnapshot) => FutureBuilder<String>(
                        future: code,
                        builder: (context, codeSnapshot) {
                          if (lotSnapshot.hasError || codeSnapshot.hasError) {
                            return const Text(
                              'Could not prepare the run. Go back and try again.',
                            );
                          }
                          if (!lotSnapshot.hasData || !codeSnapshot.hasData) {
                            return const SkeletonLoader(lines: 3);
                          }
                          return Card(
                            child: Padding(
                              padding: AppSpacing.inset,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  BatchTag(code: codeSnapshot.data!),
                                  const SizedBox(height: 12),
                                  Text(bean?.name ?? 'Beans'),
                                  Text('${_kg(grams ?? 0)} taken'),
                                  const SizedBox(height: 8),
                                  const Text('Oldest lots first'),
                                  for (final lot in lotSnapshot.data!)
                                    Text(
                                      '${lot.supplier} · ${lot.id.startsWith('opening_') ? 'Earlier stock' : lot.receivedAt.toDate().toLocal().toString().substring(0, 10)} · ${_kg(lot.quantityG)}',
                                    ),
                                  if (linkRequisition &&
                                      requisitionNumber != null)
                                    Text('Requisition $requisitionNumber'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: saving
                              ? null
                              : () => setState(() => step = 1),
                          child: const Text('Back'),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed:
                              saving ||
                                  !reviewReady ||
                                  bean == null ||
                                  grams == null
                              ? null
                              : () async {
                                  setState(() => saving = true);
                                  try {
                                    final result = await widget.repository
                                        .startProductionRun(
                                          userId: widget.userId,
                                          beans: bean,
                                          takeG: grams,
                                          batchCode: previewCode!,
                                          requisitionId: linkRequisition
                                              ? requisitionId
                                              : null,
                                        )
                                        .timeout(const Duration(seconds: 20));
                                    await _lightHaptic();
                                    if (context.mounted) {
                                      setState(() => createdCode = result);
                                    }
                                  } catch (error, stack) {
                                    debugPrint(
                                      'Inventory production start failed: ${error is FirebaseException ? error.code : error.runtimeType}: $error\n$stack',
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                "Couldn't save. Check your connection and try again.",
                                              ),
                                            ),
                                          );
                                    }
                                  } finally {
                                    if (mounted) setState(() => saving = false);
                                  }
                                },
                          child: Text(saving ? 'Starting…' : 'Start'),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
  );

  Widget _success() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          builder: (context, value, _) => Transform.scale(
            scale: value,
            child: const Icon(Icons.check_circle, size: 72),
          ),
        ),
        const Text('Production run started'),
        BatchTag(code: createdCode!),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

class ProductionFinishPreview extends StatelessWidget {
  const ProductionFinishPreview({
    super.key,
    required this.run,
    required this.items,
    required this.count120,
    required this.count75,
    required this.onChanged,
  });
  final ProductionRun run;
  final List<InventoryItem> items;
  final int count120, count75;
  final void Function(int size, int value) onChanged;
  @override
  Widget build(BuildContext context) {
    final plan = planProductionFinish(
      beanVariant: run.beanVariant ?? 'dried',
      items: items,
      count120: count120,
      count75: count75,
    );
    final taken = run.driedBeanWeightG;
    final over = plan.expectedWeightG > taken;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (size, count) in [(120, count120), (75, count75)])
          Card(
            child: Padding(
              padding: AppSpacing.inset,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.grid_view_rounded),
                      const SizedBox(width: 8),
                      Text(
                        '$size g packs',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  QtyStepper(
                    value: count,
                    onChanged: (value) => onChanged(size, value),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text('Expected ${_kg(plan.expectedWeightG)} of ${_kg(taken)} taken'),
        TweenAnimationBuilder<double>(
          tween: Tween(
            begin: 0,
            end: taken == 0 ? 0 : (plan.expectedWeightG / taken).clamp(0, 1),
          ),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          builder: (context, value, _) => LinearProgressIndicator(value: value),
        ),
        Text(
          'Processing loss: ${_kg((taken - plan.expectedWeightG).clamp(0, taken))}',
        ),
        if (over)
          const Text(
            'Finished packs weigh more than the beans taken. Reduce the packs before finishing.',
          ),
        const SizedBox(height: 12),
        Text(
          'Packaging to be used',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        PreviewList(
          entries: [
            for (final row in plan.packaging)
              PreviewEntry(
                row.item.name,
                row.count,
                row.remaining,
                status: stockStatus(row.remaining, row.item.reorderLevel),
              ),
          ],
        ),
        if (plan.missingItems)
          const Text('A matching product, packaging, or sticker is missing.'),
        if (plan.shortage)
          const Text(
            'Not enough packaging or stickers. Add stock before finishing.',
          ),
        if (!plan.shortage &&
            plan.packaging.any((row) => row.remaining <= row.item.reorderLevel))
          const Text('Some supplies will be Low after this run.'),
      ],
    );
  }
}

class FinishProductionRunScreen extends StatefulWidget {
  const FinishProductionRunScreen({
    super.key,
    required this.repository,
    required this.userId,
    required this.run,
    this.catalog,
  });
  final InventoryRepository repository;
  final String userId;
  final ProductionRun run;
  final Stream<List<InventoryItem>>? catalog;
  @override
  State<FinishProductionRunScreen> createState() =>
      _FinishProductionRunScreenState();
}

class _FinishProductionRunScreenState extends State<FinishProductionRunScreen> {
  late final Stream<List<InventoryItem>> catalog =
      widget.catalog ?? widget.repository.watchCatalog();
  int count120 = 0, count75 = 0;
  bool saving = false, finished = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Finish production run')),
    body: finished
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  builder: (context, value, _) => Transform.scale(
                    scale: value,
                    child: const Icon(Icons.check_circle, size: 72),
                  ),
                ),
                const Text('Production run finished'),
                BatchTag(code: widget.run.batchCode ?? widget.run.id),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          )
        : StreamBuilder<List<InventoryItem>>(
            stream: catalog,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('Could not load stock. Try again.'),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: SkeletonLoader(),
                );
              }
              final items = snapshot.data!;
              final plan = planProductionFinish(
                beanVariant: widget.run.beanVariant ?? 'dried',
                items: items,
                count120: count120,
                count75: count75,
              );
              return ListView(
                padding: AppSpacing.inset,
                children: [
                  BatchTag(code: widget.run.batchCode ?? widget.run.id),
                  const SizedBox(height: 12),
                  ProductionFinishPreview(
                    run: widget.run,
                    items: items,
                    count120: count120,
                    count75: count75,
                    onChanged: (size, value) => setState(() {
                      if (size == 120) {
                        count120 = value;
                      } else {
                        count75 = value;
                      }
                    }),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed:
                        saving || !plan.canFinish(widget.run.driedBeanWeightG)
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              await widget.repository
                                  .finishProductionRun(
                                    run: widget.run,
                                    userId: widget.userId,
                                    outputs: plan.outputs,
                                    catalog: items,
                                  )
                                  .timeout(const Duration(seconds: 20));
                              await _lightHaptic();
                              if (mounted) setState(() => finished = true);
                            } catch (error, stack) {
                              debugPrint(
                                'Inventory production finish failed: ${error is FirebaseException ? error.code : error.runtimeType}: $error\n$stack',
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Couldn't save. Check your connection and try again.",
                                    ),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => saving = false);
                            }
                          },
                    child: Text(saving ? 'Finishing…' : 'Finish'),
                  ),
                ],
              );
            },
          ),
  );
}
