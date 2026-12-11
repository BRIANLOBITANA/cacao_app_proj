import 'package:material_ui/material_ui.dart';

import '../../models/fermentation_batch.dart';
import '../../models/firestore_enums.dart';
import '../../features/inventory/wet_locations.dart';
import '../app_spacing.dart';
import 'status_badge.dart';

class InventoryBatchCard extends StatelessWidget {
  const InventoryBatchCard({
    super.key,
    required this.batch,
    required this.now,
    required this.onComplete,
  });
  final FermentationBatch batch;
  final DateTime now;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final remaining = batch.endsAt.toDate().difference(now);
    final total = batch.endsAt
        .toDate()
        .difference(batch.startedAt.toDate())
        .inSeconds;
    final progress = total <= 0
        ? 1.0
        : (1 - remaining.inSeconds / total).clamp(0, 1).toDouble();
    final stage = batch.stageAt(now);
    final weight = (batch.displayWeightG / 1000).toStringAsFixed(1);
    return Card(
      child: Padding(
        padding: AppSpacing.inset,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${fermentationBoxLabel(batch.boxNumber)} · ${batch.supplier ?? 'Supplier unknown'}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(
                  label: stage,
                  type: stage == 'Ready'
                      ? StatusType.attention
                      : stage == 'Done'
                      ? StatusType.optimal
                      : StatusType.neutral,
                ),
              ],
            ),
            AppSpacing.smallGap,
            Text(
              '$weight kg · Started ${batch.startedAt.toDate().toLocal().toString().substring(0, 10)}',
            ),
            if (batch.supplier != null) ...[
              Text(
                '${batch.supplier} · ${fermentationBoxLabel(batch.boxNumber)}',
              ),
              Text('Receipt ${batch.purchaseRef ?? '—'}'),
            ],
            if (batch.fermentedRack case final rack?) Text('Rack: $rack'),
            if (batch.legacyReceiving)
              const Text('Some original receiving details are unavailable.'),
            if (batch.purchaseWeightG != null && batch.varianceG != null) ...[
              Text(
                'Expected delivery weight ${(batch.purchaseWeightG! / 1000).toStringAsFixed(3)} kg',
              ),
              Text(
                batch.varianceG! >= 0 && batch.varianceG! <= 1
                    ? 'Weights match'
                    : '${batch.varianceG! < 0 ? 'Shortage' : 'Excess'}: ${(batch.varianceG!.abs() / 1000).toStringAsFixed(3)} kg',
              ),
            ],
            AppSpacing.smallGap,
            LinearProgressIndicator(value: progress),
            AppSpacing.smallGap,
            Text(
              stage == 'Ready'
                  ? 'Ready to move to sun drying'
                  : stage == 'Done'
                  ? 'Completed'
                  : '${remaining.inDays}d ${remaining.inHours.remainder(24)}h left',
            ),
            Text(
              'Ends ${batch.endsAt.toDate().toLocal().toString().substring(0, 16)}',
            ),
            if (stage == 'Ready' &&
                batch.status == FermentationStatus.fermenting) ...[
              AppSpacing.smallGap,
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onComplete,
                  child: const Text('Move to sun drying'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
