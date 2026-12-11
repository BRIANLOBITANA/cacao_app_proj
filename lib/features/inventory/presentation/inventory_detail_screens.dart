import 'package:material_ui/material_ui.dart';

import '../../../data/inventory_repository.dart';
import '../../../models/drying_run.dart';
import '../../../models/fermentation_batch.dart';
import '../../../models/production_run.dart';
import '../wet_locations.dart';
import 'inventory_charts.dart';
import 'inventory_components.dart';

class WetBeanLotDetailScreen extends StatelessWidget {
  const WetBeanLotDetailScreen({
    super.key,
    required this.repository,
    this.batch,
    this.drying,
  });
  final InventoryRepository repository;
  final FermentationBatch? batch;
  final DryingRun? drying;

  @override
  Widget build(BuildContext context) {
    if (batch == null && drying?.sourceBatchId != null) {
      return FutureBuilder<FermentationBatch?>(
        future: repository.getFermentationBatch(drying!.sourceBatchId!),
        builder: (context, snapshot) => _body(context, snapshot.data),
      );
    }
    return _body(context, batch);
  }

  Widget _body(BuildContext context, FermentationBatch? source) {
    final wet =
        source?.wetWeightG ?? drying?.wetWeightG ?? drying?.inputWeightG;
    final afterFermentation = source?.finalWeightG ?? drying?.inputWeightG;
    final stages = <WeightStage>[
      if (wet != null) WeightStage('Wet', wet),
      if (afterFermentation != null)
        WeightStage('After fermentation', afterFermentation),
      if (drying?.outputWeightG != null)
        WeightStage('After drying', drying!.outputWeightG!),
    ];
    final title = drying != null
        ? 'Sun Drying Rack ${drying!.rackNumber ?? ''}'
        : fermentationBoxLabel(source?.boxNumber);
    return Scaffold(
      appBar: AppBar(title: const Text('Wet-bean lot')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          Text(source?.supplier ?? drying?.supplier ?? 'Supplier unavailable'),
          const SizedBox(height: 20),
          if (stages.length > 1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: WeightStagesChart(stages: stages),
              ),
            ),
          if (stages.length <= 1)
            const Text('Weight stages will appear after the next move.'),
          if (drying?.rainExtensionDays != null &&
              drying!.rainExtensionDays > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Sun drying extended ${drying!.rainExtensionDays} days for rain.',
            ),
            if (drying!.rainNote?.isNotEmpty == true) Text(drying!.rainNote!),
          ],
        ],
      ),
    );
  }
}

class ProductionRunDetailScreen extends StatelessWidget {
  const ProductionRunDetailScreen({super.key, required this.run});
  final ProductionRun run;

  @override
  Widget build(BuildContext context) {
    final finished = run.outputs.entries.fold<int>(
      0,
      (total, entry) =>
          total + (int.tryParse(entry.key) ?? 0) * entry.value.count,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Production run')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (run.batchCode != null) BatchTag(code: run.batchCode!),
          const SizedBox(height: 12),
          Text(
            run.beanVariant == 'fermented'
                ? 'Fermented beans · FT'
                : 'Dried beans · TB',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(run.status == 'in_progress' ? 'In progress' : 'Finished'),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: WeightStagesChart(
                stages: [
                  WeightStage('Taken for run', run.driedBeanWeightG),
                  if (run.status != 'in_progress' && run.outputs.isNotEmpty)
                    WeightStage('Finished packs', finished),
                ],
              ),
            ),
          ),
          if (run.status != 'in_progress' && run.outputs.isEmpty)
            const Text(
              'Finished-pack weight is unavailable for this older run.',
            ),
          const SizedBox(height: 16),
          Text('Source lots', style: Theme.of(context).textTheme.titleMedium),
          if (run.sourceLots.isEmpty) const Text('Source details unavailable.'),
          for (final lot in run.sourceLots)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(lot.supplier),
              subtitle: Text(
                'Received ${lot.receivedAt.toDate().toLocal().toString().substring(0, 10)}',
              ),
              trailing: Text('${(lot.quantityG / 1000).toStringAsFixed(2)} kg'),
            ),
          if (run.status != 'in_progress') ...[
            const SizedBox(height: 16),
            Text(
              'Finished packs',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (run.outputs.isEmpty)
              Text('${run.tableaCount} packs recorded in this older run.'),
            for (final entry in run.outputs.entries)
              if (entry.value.count > 0)
                ListTile(
                  title: Text('${entry.key} g tablea'),
                  trailing: Text('${entry.value.count} packs'),
                ),
          ],
        ],
      ),
    );
  }
}
