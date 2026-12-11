import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_providers.dart';
import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/app_alert.dart';
import '../../../models/drying_run.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/inventory_item.dart';
import '../../../models/stock_movement.dart';
import '../../requisitions/presentation/requisition_form_screen.dart';
import '../../receiving/presentation/receiving_screen.dart';
import 'inventory_screen.dart';
import 'inventory_workflows_screen.dart';

class InventoryHomeView extends ConsumerStatefulWidget {
  const InventoryHomeView({super.key, this.catalog, this.batches});
  final Stream<List<InventoryItem>>? catalog;
  final Stream<List<FermentationBatch>>? batches;

  @override
  ConsumerState<InventoryHomeView> createState() => _InventoryHomeViewState();
}

class _InventoryHomeViewState extends ConsumerState<InventoryHomeView>
    with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 4, vsync: this);
  final expanded = <InventoryCategory, bool>{
    for (final c in InventoryCategory.values) c: true,
  };
  String filter = 'All';
  String historyFilter = 'All';
  int historyLimit = 20;
  String search = '';

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  void _sheet(Widget form) => openInventorySheet(context, form);

  void _count() => open(
    context,
    MonthlyCountScreen(
      repository: inventoryFor(context),
      onCountItem: (item) => open(context, CountScreen(item: item)),
    ),
  );

  void _production() {
    final staff = ref.read(staffProvider).value;
    if (staff != null) {
      open(
        context,
        ProductionRunsScreen(
          repository: inventoryFor(context),
          userId: staff.uid,
        ),
      );
    }
  }

  void _drying() {
    final staff = ref.read(staffProvider).value;
    if (staff != null) {
      open(
        context,
        DryingRunsScreen(repository: inventoryFor(context), userId: staff.uid),
      );
    }
  }

  void _moveBeans(List<FermentationBatch> batches, List<DryingRun> drying) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final batch in batches)
              ListTile(
                title: Text(batch.displayCode),
                subtitle: const Text('Complete into fermented rack'),
                onTap: () {
                  Navigator.pop(sheet);
                  _sheet(CompleteBatchScreen(batch: batch));
                },
              ),
            for (final run in drying)
              ListTile(
                title: Text(
                  'Drying run · ${quantity(run.inputWeightG, InventoryUnit.g)}',
                ),
                subtitle: const Text('Move to rack'),
                onTap: () {
                  Navigator.pop(sheet);
                  final staff = ref.read(staffProvider).value;
                  if (staff != null) {
                    open(
                      context,
                      CompleteDryingScreen(
                        repository: inventoryFor(context),
                        userId: staff.uid,
                        run: run,
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  void _actions(
    List<InventoryItem> items,
    List<FermentationBatch> batches,
    List<DryingRun> drying,
  ) {
    final active = batches
        .where((b) => b.status == FermentationStatus.fermenting)
        .toList();
    final wet = drying.where((d) => d.status == DryingStatus.drying).toList();
    final tablea = items
        .where((i) => i.category == InventoryCategory.tablea)
        .toList();
    final packaging = items
        .where((i) => i.category == InventoryCategory.packaging)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: AppSpacing.inset,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                'Inventory actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              _action(
                sheet,
                Icons.play_arrow,
                'Start processing batch',
                null,
                _production,
              ),
              _action(
                sheet,
                Icons.check,
                'Finish batch',
                'No batch in progress',
                null,
              ),
              _action(
                sheet,
                Icons.move_down,
                'Move beans',
                active.isEmpty && wet.isEmpty
                    ? 'No beans fermenting or drying'
                    : null,
                () => _moveBeans(active, wet),
              ),
              _action(
                sheet,
                Icons.remove_circle_outline,
                'Take out tablea',
                tablea.isEmpty ? 'No tablea in stock' : null,
                () => open(
                  context,
                  const SelectItemScreen(
                    title: 'Take out tablea',
                    action: 'out',
                    category: InventoryCategory.tablea,
                  ),
                ),
              ),
              _action(
                sheet,
                Icons.add_box_outlined,
                'Stock in packaging',
                packaging.isEmpty ? 'No packaging items' : null,
                () => open(
                  context,
                  const SelectItemScreen(
                    title: 'Stock in packaging',
                    action: 'receive',
                    category: InventoryCategory.packaging,
                  ),
                ),
              ),
              _action(
                sheet,
                Icons.fact_check_outlined,
                'Start monthly count',
                null,
                _count,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
    BuildContext sheet,
    IconData icon,
    String label,
    String? reason,
    VoidCallback? action,
  ) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    subtitle: reason == null ? null : Text(reason),
    enabled: reason == null && action != null,
    onTap: reason != null || action == null
        ? null
        : () {
            Navigator.pop(sheet);
            action();
          },
  );

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(visibleAlertsProvider).value ?? const <AppAlert>[];
    final inventoryAlerts = alerts.where(_inventoryAlert).toList();
    final openAlerts = inventoryAlerts.where((a) => !a.isRead).length;
    return StreamBuilder<List<InventoryItem>>(
      stream: widget.catalog ?? inventoryFor(context).watchCatalog(),
      builder: (context, stock) => StreamBuilder<List<FermentationBatch>>(
        stream: widget.batches ?? inventoryFor(context).watchActiveBatches(),
        builder: (context, batchSnapshot) => StreamBuilder<List<DryingRun>>(
          stream: widget.catalog == null
              ? inventoryFor(context).watchDryingRuns()
              : Stream.value(const <DryingRun>[]),
          builder: (context, dryingSnapshot) {
            final items = stock.data ?? const <InventoryItem>[];
            final batches = batchSnapshot.data ?? const <FermentationBatch>[];
            final drying = dryingSnapshot.data ?? const <DryingRun>[];
            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: AppBar(
                toolbarHeight: 56,
                title: const Text('Inventory'),
                actions: [
                  PopupMenuButton<String>(
                    tooltip: 'Inventory menu',
                    onSelected: (choice) => open(
                      context,
                      choice == 'reports'
                          ? const ReportsScreen()
                          : const InventorySettingsScreen(),
                    ),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'reports',
                        child: Text('Export reports'),
                      ),
                      PopupMenuItem(
                        value: 'settings',
                        child: Text('Inventory settings'),
                      ),
                    ],
                  ),
                ],
                bottom: TabBar(
                  controller: tabs,
                  isScrollable: false,
                  labelColor: AppColors.onAppBar,
                  unselectedLabelColor: AppColors.onAppBar.withValues(
                    alpha: .75,
                  ),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                  ),
                  indicatorColor: AppColors.buttonGold,
                  indicatorWeight: 3,
                  labelPadding: EdgeInsets.zero,
                  tabs: [
                    const Tab(text: 'Summary'),
                    const Tab(
                      child: Text('In progress', textAlign: TextAlign.center),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Flexible(
                            child: Text(
                              'Alerts',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (openAlerts > 0) ...[
                            const SizedBox(width: 2),
                            CircleAvatar(
                              radius: 9,
                              backgroundColor: AppColors.alert,
                              child: Text(
                                '$openAlerts',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Tab(text: 'History'),
                  ],
                ),
              ),
              floatingActionButton: FloatingActionButton(
                tooltip: 'Inventory actions',
                onPressed: () => _actions(items, batches, drying),
                child: const Icon(Icons.add),
              ),
              body: stock.hasError
                  ? Center(child: Text('Could not load stock: ${stock.error}'))
                  : !stock.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: tabs,
                      children: [
                        _summary(items, batches, drying, openAlerts),
                        _progress(batches, drying),
                        _alerts(inventoryAlerts),
                        _history(items),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  bool _inventoryAlert(AppAlert a) =>
      a.type == AlertType.lowStock ||
      a.type == AlertType.fermentation ||
      a.type == AlertType.quality ||
      (a.type == AlertType.system &&
          (a.targetType == 'inventoryItem' || a.targetType == 'dryingRun'));

  Widget _tile(
    String label,
    String value,
    IconData icon,
    VoidCallback tap, {
    bool warning = false,
  }) => Card(
    color: AppColors.surface,
    margin: EdgeInsets.zero,
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: warning ? AppColors.warning : AppColors.primary),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: warning ? AppColors.warning : null),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _summary(
    List<InventoryItem> items,
    List<FermentationBatch> batches,
    List<DryingRun> drying,
    int alerts,
  ) {
    final low = items.where((i) => i.quantityOnHand <= i.reorderLevel).length;
    final fermented = items
        .where(
          (i) =>
              i.category == InventoryCategory.bean &&
              i.variant == InventoryVariant.fermented,
        )
        .fold<int>(0, (n, i) => n + i.quantityOnHand);
    final dried = items
        .where(
          (i) =>
              i.category == InventoryCategory.bean &&
              i.variant == InventoryVariant.dried,
        )
        .fold<int>(0, (n, i) => n + i.quantityOnHand);
    final active = batches
        .where((b) => b.status == FermentationStatus.fermenting)
        .length;
    final dryingCount = drying
        .where((d) => d.status == DryingStatus.drying)
        .length;
    final visible = items
        .where(
          (i) =>
              filter == 'All' ||
              (filter == 'Low or out' && status(i) != 'In stock') ||
              status(i) == filter ||
              (filter == 'Low' && status(i) == 'Low'),
        )
        .where((i) => i.name.toLowerCase().contains(search))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1,
          children: [
            _tile(
              'Low or out',
              '$low',
              Icons.warning_amber_rounded,
              () => setState(() => filter = 'Low or out'),
              warning: low > 0,
            ),
            _tile(
              'Alerts',
              '$alerts',
              Icons.notifications_outlined,
              () => tabs.animateTo(2),
            ),
            _tile(
              'Fermented beans on hand',
              quantity(fermented, InventoryUnit.g),
              Icons.inventory_2_outlined,
              _production,
            ),
            _tile(
              'Dried beans on hand',
              quantity(dried, InventoryUnit.g),
              Icons.grain,
              () => tabs.animateTo(1),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('In progress  ·  $active fermenting  ·  $dryingCount drying'),
        const SizedBox(height: 24),
        if (items.length > 12) ...[
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search stock',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (s) => setState(() => search = s.toLowerCase().trim()),
          ),
          Wrap(
            spacing: AppSpacing.small,
            children: [
              for (final f in ['All', 'Low', 'Out', 'Low or out'])
                ChoiceChip(
                  label: Text(f),
                  selected: filter == f,
                  onSelected: (_) => setState(() => filter = f),
                ),
            ],
          ),
        ],
        if (items.length <= 12 && filter != 'All')
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              label: Text('$filter stock'),
              onDeleted: () => setState(() => filter = 'All'),
            ),
          ),
        for (final category in InventoryCategory.values)
          _section(
            category,
            visible.where((i) => i.category == category).toList(),
            items.where((i) => i.category == category).toList(),
            batches,
          ),
      ],
    );
  }

  Widget _section(
    InventoryCategory category,
    List<InventoryItem> visible,
    List<InventoryItem> all,
    List<FermentationBatch> batches,
  ) {
    final label = switch (category) {
      InventoryCategory.bean => 'Beans',
      InventoryCategory.tablea => 'Tablea',
      InventoryCategory.packaging => 'Packaging',
    };
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 24),
      child: ExpansionTile(
        key: PageStorageKey(label),
        initiallyExpanded: expanded[category] ?? true,
        onExpansionChanged: (value) => expanded[category] = value,
        title: Text('$label (${all.length})'),
        subtitle: Text(
          '${all.where((i) => i.quantityOnHand <= i.reorderLevel).length} low or out',
        ),
        children: visible.isEmpty
            ? [const ListTile(title: Text('No matching items'))]
            : [
                for (final item in visible)
                  ListTile(
                    title: Text(item.name),
                    subtitle:
                        category == InventoryCategory.bean &&
                            item.variant == InventoryVariant.fermented &&
                            batches.isNotEmpty
                        ? Text(
                            '+ ${quantity(batches.fold<int>(0, (n, b) => n + b.wetWeightG), InventoryUnit.g)} wet beans in progress',
                          )
                        : null,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          quantity(item.quantityOnHand, item.unit),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          status(item) == 'In stock' ? 'OK' : status(item),
                          style: TextStyle(color: statusColor(item)),
                        ),
                      ],
                    ),
                    onTap: () => open(context, ItemScreen(id: item.id)),
                  ),
              ],
      ),
    );
  }

  Widget _progress(List<FermentationBatch> batches, List<DryingRun> drying) {
    final active =
        batches.where((b) => b.status == FermentationStatus.fermenting).toList()
          ..sort((a, b) => a.endsAt.compareTo(b.endsAt));
    final wet = drying.where((d) => d.status == DryingStatus.drying).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text('Fermenting', style: Theme.of(context).textTheme.titleLarge),
        if (active.isEmpty) const Text('Nothing fermenting right now.'),
        for (final batch in active)
          Card(
            color: AppColors.surface,
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: AppSpacing.inset,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    batch.displayCode,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (batch.supplier != null) Text(batch.supplier!),
                  Text(quantity(batch.wetWeightG, InventoryUnit.g)),
                  Chip(
                    label: Text(_days(batch.endsAt.toDate())),
                    backgroundColor:
                        batch.endsAt.toDate().isBefore(DateTime.now())
                        ? AppColors.alertLight
                        : AppColors.surfaceVariant,
                    labelStyle: TextStyle(
                      color: batch.endsAt.toDate().isBefore(DateTime.now())
                          ? AppColors.alert
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (!batch.endsAt.toDate().isAfter(DateTime.now()))
                    FilledButton(
                      onPressed: () =>
                          _sheet(CompleteBatchScreen(batch: batch)),
                      child: const Text('Complete into fermented rack'),
                    ),
                ],
              ),
            ),
          ),
        AppSpacing.gap,
        Text('Sun drying', style: Theme.of(context).textTheme.titleLarge),
        if (wet.isEmpty) const Text('Nothing sun drying right now.'),
        TextButton(onPressed: _drying, child: const Text('Start sun drying')),
        for (final run in wet)
          Card(
            color: AppColors.surface,
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: AppSpacing.inset,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Drying run',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(quantity(run.inputWeightG, InventoryUnit.g)),
                  FilledButton(
                    onPressed: () => open(
                      context,
                      CompleteDryingScreen(
                        repository: inventoryFor(context),
                        userId: ref.read(staffProvider).value!.uid,
                        run: run,
                      ),
                    ),
                    child: const Text('Move to rack'),
                  ),
                ],
              ),
            ),
          ),
        AppSpacing.gap,
        Text('Processing', style: Theme.of(context).textTheme.titleLarge),
        const Text('No batch in progress.'),
      ],
    );
  }

  String _days(DateTime due) {
    final duration = due.difference(DateTime.now());
    if (duration.isNegative) {
      return 'Overdue by ${(-duration.inMinutes / 1440).ceil()} days';
    }
    if (duration.inDays == 0) return 'Due today';
    return '${duration.inDays} days left';
  }

  Widget _alerts(List<AppAlert> alerts) {
    final open = alerts.where((a) => !a.isRead).toList();
    final done = alerts.where((a) => a.isRead).toList();
    int group(AppAlert a) =>
        a.type == AlertType.fermentation || a.type == AlertType.quality
        ? 0
        : a.type == AlertType.lowStock
        ? 1
        : 2;
    open.sort((a, b) => group(a).compareTo(group(b)));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (open.isEmpty) const Text('No alerts need action right now.'),
        for (var i = 0; i < 3; i++) ...[
          if (open.any((a) => group(a) == i))
            Text(
              ['Needs action now', 'Low stock', 'Reminders'][i],
              style: Theme.of(context).textTheme.titleLarge,
            ),
          for (final alert in open.where((a) => group(a) == i))
            _alertCard(alert),
        ],
        if (done.isNotEmpty)
          ExpansionTile(
            title: Text('Done (${done.length})'),
            children: [for (final a in done) _alertCard(a)],
          ),
      ],
    );
  }

  Widget _alertCard(AppAlert alert) => Card(
    color: AppColors.surface,
    margin: const EdgeInsets.only(top: 12),
    child: Dismissible(
      key: ValueKey(alert.id),
      direction: alert.isRead
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: AppColors.success,
        alignment: Alignment.centerRight,
        child: const Icon(Icons.done),
      ),
      onDismissed: (_) async {
        await ref.read(alertsRepositoryProvider).markAsRead(alert.id);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Alert moved to Done')));
        }
      },
      child: Padding(
        padding: AppSpacing.inset,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  alert.type == AlertType.lowStock
                      ? Icons.inventory_2_outlined
                      : Icons.priority_high_rounded,
                  color: alert.type == AlertType.lowStock
                      ? AppColors.warning
                      : AppColors.alert,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(alert.message),
            Text(
              alert.createdAt.toDate().toLocal().toString().substring(0, 16),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (!alert.isRead)
              TextButton(
                onPressed: () {
                  if (alert.type == AlertType.lowStock) {
                    open(
                      context,
                      RequisitionFormScreen(initialItemId: alert.targetId),
                    );
                  } else if (alert.type == AlertType.fermentation) {
                    tabs.animateTo(1);
                  } else {
                    open(context, const BatchScreen(discrepancies: true));
                  }
                },
                child: Text(
                  alert.type == AlertType.lowStock
                      ? 'Create requisition'
                      : alert.type == AlertType.fermentation
                      ? 'Move to sun drying'
                      : 'View discrepancy',
                ),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _history(List<InventoryItem> items) =>
      StreamBuilder<List<StockMovement>>(
        stream: widget.catalog == null
            ? inventoryFor(context).watchStockMovements(limit: historyLimit)
            : Stream.value(const <StockMovement>[]),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final movements = snapshot.data!;
          final filtered = movements.where((m) {
            if (historyFilter == 'All') return true;
            final item = items.where((i) => i.id == m.itemId).firstOrNull;
            return historyFilter == 'Corrections'
                ? m.reversalOf != null
                : item?.category.name.toLowerCase() ==
                      historyFilter.toLowerCase().replaceAll('beans', 'bean');
          }).toList();
          final groups = <String, List<StockMovement>>{};
          for (final movement in filtered) {
            groups
                .putIfAbsent(
                  movement.productionRunId == null
                      ? movement.id
                      : 'run_${movement.productionRunId}',
                  () => [],
                )
                .add(movement);
          }
          final entries = groups.values.toList()
            ..sort((a, b) => b.first.createdAt.compareTo(a.first.createdAt));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Wrap(
                spacing: AppSpacing.small,
                children: [
                  for (final f in [
                    'All',
                    'Beans',
                    'Tablea',
                    'Packaging',
                    'Corrections',
                  ])
                    ChoiceChip(
                      label: Text(f),
                      selected: historyFilter == f,
                      onSelected: (_) => setState(() => historyFilter = f),
                    ),
                ],
              ),
              if (widget.catalog == null)
                TextButton(
                  onPressed: () => open(context, const DryStorageScreen()),
                  child: const Text('Dried bean storage'),
                ),
              if (movements.isEmpty) const Text('No stock history yet.'),
              for (var index = 0; index < entries.length; index++) ...[
                if (index == 0 ||
                    !_sameDay(
                      entries[index].first.createdAt.toDate().toLocal(),
                      entries[index - 1].first.createdAt.toDate().toLocal(),
                    ))
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 12),
                    child: Text(
                      _dateHeader(entries[index].first.createdAt.toDate()),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                if (entries[index].first.productionRunId != null)
                  Card(
                    color: AppColors.surface,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ExpansionTile(
                      title: Text(
                        _runTitle(entries[index]),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        _time(entries[index].first.createdAt.toDate()),
                      ),
                      children: [
                        for (final movement in entries[index])
                          _movementTile(movement, items),
                      ],
                    ),
                  )
                else
                  Card(
                    color: AppColors.surface,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: _movementTile(entries[index].first, items),
                  ),
              ],
              if (movements.length >= historyLimit)
                TextButton(
                  onPressed: () => setState(() => historyLimit += 20),
                  child: const Text('Load more'),
                ),
            ],
          );
        },
      );

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateHeader(DateTime date) {
    final local = date.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }

  String _time(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return '$hour:${local.minute.toString().padLeft(2, '0')} ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  String _runTitle(List<StockMovement> movements) {
    final output = movements
        .where((m) => m.type == StockMovementType.stockIn)
        .firstOrNull;
    return output == null
        ? 'Production run'
        : 'Made ${output.quantity} ${output.itemName}';
  }

  Widget _movementTile(StockMovement movement, List<InventoryItem> items) {
    final item = items.where((i) => i.id == movement.itemId).firstOrNull;
    final correction =
        movement.reversalOf != null || movement.stockCountId != null;
    final added = movement.type == StockMovementType.stockIn;
    final color = correction
        ? AppColors.warning
        : added
        ? AppColors.success
        : AppColors.alert;
    final reason = movement.productionRunId != null
        ? 'Production material'
        : movement.reason;
    return ListTile(
      leading: Icon(
        correction
            ? Icons.edit_outlined
            : added
            ? Icons.add_circle_outline
            : Icons.remove_circle_outline,
        color: color,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              movement.itemName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${added ? '+' : '-'}${quantity(movement.quantity, item?.unit ?? InventoryUnit.pcs)}',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      subtitle: Text(
        '$reason · ${_time(movement.createdAt.toDate())}',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      onTap: item == null
          ? null
          : () => open(context, MovementHistoryScreen(item: item)),
    );
  }
}
