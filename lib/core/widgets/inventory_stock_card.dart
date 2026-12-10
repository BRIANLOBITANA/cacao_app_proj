import 'package:material_ui/material_ui.dart';

import '../../models/firestore_enums.dart';
import '../../models/inventory_item.dart';
import '../app_spacing.dart';
import 'status_badge.dart';

class InventoryStockCard extends StatelessWidget {
  const InventoryStockCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final InventoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = item.quantityOnHand == 0
        ? 'Out'
        : item.quantityOnHand <= item.reorderLevel
        ? 'Low'
        : 'OK';
    final amount = item.unit == InventoryUnit.g
        ? '${(item.quantityOnHand / 1000).toStringAsFixed(item.quantityOnHand % 1000 == 0 ? 0 : 3)} kg'
        : '${item.quantityOnHand} pcs';
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.inset,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StatusBadge(
                    label: level,
                    type: level == 'Out'
                        ? StatusType.alert
                        : level == 'Low'
                        ? StatusType.attention
                        : StatusType.optimal,
                  ),
                ],
              ),
              AppSpacing.smallGap,
              Text(item.sizeG == null ? amount : '${item.sizeG} g · $amount'),
              AppSpacing.smallGap,
              LinearProgressIndicator(
                value: item.reorderLevel == 0
                    ? 1
                    : (item.quantityOnHand / item.reorderLevel)
                          .clamp(0, 1)
                          .toDouble(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
