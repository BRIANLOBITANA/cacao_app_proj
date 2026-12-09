import 'package:material_ui/material_ui.dart';

import '../../../core/app_services.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/weights.dart';
import '../../../core/widgets/grade_chip.dart';
import '../../../data/quality_repository.dart';
import '../../../models/supplier.dart';
import 'new_inspection_screen.dart';

/// Supplier Quality screen: suppliers with their current grade and the most
/// recent inspections. Data comes from the repositories, never from Firestore
/// directly.
class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  void _openNewInspection(BuildContext context, {String? supplierId}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NewInspectionScreen(initialSupplierId: supplierId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.maybeOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Supplier Quality')),
      floatingActionButton: services == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openNewInspection(context),
              icon: const Icon(Icons.fact_check_rounded),
              label: const Text('New inspection'),
            ),
      body: services == null
          ? const _Notice('Firebase is not available on this platform.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.lg,
                AppSpacing.screenHorizontal,
                96,
              ),
              children: [
                _SupplierList(
                  stream: services.suppliers.watchSuppliers(),
                  onTap: (supplier) =>
                      _openNewInspection(context, supplierId: supplier.id),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Recent inspections',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                _RecentInspections(
                  stream: services.quality.watchRecentInspectionEntries(),
                ),
              ],
            ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _SupplierList extends StatelessWidget {
  const _SupplierList({required this.stream, required this.onTap});

  final Stream<List<Supplier>> stream;
  final ValueChanged<Supplier> onTap;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Supplier>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _Notice('Could not load suppliers.');
        }
        final suppliers = snapshot.data;
        if (suppliers == null) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (suppliers.isEmpty) {
          return const _Notice('No suppliers yet.');
        }
        return Column(
          children: [
            for (final supplier in suppliers) ...[
              _SupplierCard(supplier: supplier, onTap: () => onTap(supplier)),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.supplier, required this.onTap});

  final Supplier supplier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      supplier.isRegular ? 'Regular supplier' : 'Not regular',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              GradeChip(grade: supplier.currentGrade),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentInspections extends StatelessWidget {
  const _RecentInspections({required this.stream});

  final Stream<List<InspectionEntry>> stream;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<InspectionEntry>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _Notice('Could not load inspections.');
        }
        final entries = snapshot.data;
        if (entries == null) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (entries.isEmpty) {
          return const _Notice('No inspections recorded yet.');
        }
        return Column(
          children: [
            for (final entry in entries) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.inspection.supplierName,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${_date(entry)} · '
                              '${formatKg(entry.inspection.defectiveWeightG)} of '
                              '${formatKg(entry.inspection.totalWeightG)} kg · '
                              '${formatDefectPercent(entry.inspection.defectiveWeightG, entry.inspection.totalWeightG)}',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (entry.pendingSync) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.sync_rounded,
                                    size: AppSpacing.lg,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Pending sync',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      GradeChip(grade: entry.inspection.grade),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }

  static String _date(InspectionEntry entry) {
    final date = entry.inspection.inspectedAt.toDate();
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
