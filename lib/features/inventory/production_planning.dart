import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_enums.dart';
import '../../models/production_run.dart';
import '../../models/stock_movement.dart';
import '../../models/inventory_item.dart';

class PackagingUse {
  const PackagingUse(this.item, this.count);
  final InventoryItem item;
  final int count;
  int get remaining => item.quantityOnHand - count;
}

class ProductionFinishPlan {
  const ProductionFinishPlan({
    required this.outputs,
    required this.packaging,
    required this.expectedWeightG,
    required this.missingItems,
  });
  final Map<int, ProductionOutput> outputs;
  final List<PackagingUse> packaging;
  final int expectedWeightG;
  final bool missingItems;
  bool get shortage => packaging.any((row) => row.remaining < 0);
  bool canFinish(int beansTakenG) =>
      !missingItems &&
      !shortage &&
      outputs.values.fold<int>(0, (n, output) => n + output.count) > 0 &&
      expectedWeightG <= beansTakenG;
}

ProductionFinishPlan planProductionFinish({
  required String beanVariant,
  required List<InventoryItem> items,
  required int count120,
  required int count75,
}) {
  if (count120 < 0 || count75 < 0) {
    throw ArgumentError('Pack counts cannot be negative.');
  }
  final tableaVariant = beanVariant == 'fermented'
      ? InventoryVariant.fermentedTablea
      : InventoryVariant.regularTablea;
  final outputs = <int, ProductionOutput>{};
  final packaging = <PackagingUse>[];
  var missing = false;
  for (final (size, count) in [(120, count120), (75, count75)]) {
    if (count == 0) {
      outputs[size] = const ProductionOutput(
        count: 0,
        tableaItemId: '',
        pouchItemId: '',
        stickerItemId: '',
      );
      continue;
    }
    InventoryItem? find(bool Function(InventoryItem) matches) =>
        items.where(matches).firstOrNull;
    final tablea = find(
      (i) =>
          i.category == InventoryCategory.tablea &&
          i.variant == tableaVariant &&
          i.sizeG == size,
    );
    final pouch = find(
      (i) =>
          i.category == InventoryCategory.packaging &&
          i.variant == InventoryVariant.pouch &&
          i.sizeG == size,
    );
    final sticker = find(
      (i) =>
          i.category == InventoryCategory.packaging &&
          i.variant == InventoryVariant.sticker &&
          i.sizeG == size &&
          i.productVariant == tableaVariant,
    );
    if (tablea == null || pouch == null || sticker == null) {
      missing = true;
      continue;
    }
    outputs[size] = ProductionOutput(
      count: count,
      tableaItemId: tablea.id,
      pouchItemId: pouch.id,
      stickerItemId: sticker.id,
    );
    packaging.add(PackagingUse(pouch, count));
    packaging.add(PackagingUse(sticker, count));
  }
  return ProductionFinishPlan(
    outputs: outputs,
    packaging: packaging,
    expectedWeightG: expectedFinishedWeightG(count120, count75),
    missingItems: missing,
  );
}

/// Reconstructs remaining lots from the complete movement history, oldest first.
List<SourceLot> allocateFifoLots({
  required String itemId,
  required int currentQuantityG,
  required int takeG,
  required List<StockMovement> movements,
  Map<String, String> suppliers = const {},
}) {
  if (takeG <= 0 || takeG > currentQuantityG) {
    throw ArgumentError('Enter a weight within the rack balance.');
  }
  final ordered = [...movements]
    ..sort((a, b) {
      final byDate = a.createdAt.compareTo(b.createdAt);
      return byDate == 0 ? a.id.compareTo(b.id) : byDate;
    });
  final net = ordered.fold<int>(
    0,
    (n, m) =>
        n + (m.type == StockMovementType.stockIn ? m.quantity : -m.quantity),
  );
  final opening = currentQuantityG - net;
  if (opening < 0) {
    throw StateError('Stock history does not match the rack balance.');
  }
  final queue = <SourceLot>[
    if (opening > 0)
      SourceLot(
        id: 'opening_$itemId',
        receivedAt: Timestamp.fromDate(DateTime.utc(2000)),
        supplier: 'Earlier stock',
        quantityG: opening,
      ),
  ];
  for (final movement in ordered) {
    if (movement.type == StockMovementType.stockIn) {
      queue.add(
        SourceLot(
          id: movement.id,
          receivedAt: movement.createdAt,
          supplier: suppliers[movement.id] ?? 'Supplier unavailable',
          quantityG: movement.quantity,
        ),
      );
    } else {
      var toUse = movement.quantity;
      while (toUse > 0 && queue.isNotEmpty) {
        final oldest = queue.removeAt(0);
        if (oldest.quantityG > toUse) {
          queue.insert(
            0,
            SourceLot(
              id: oldest.id,
              receivedAt: oldest.receivedAt,
              supplier: oldest.supplier,
              quantityG: oldest.quantityG - toUse,
            ),
          );
          toUse = 0;
        } else {
          toUse -= oldest.quantityG;
        }
      }
      if (toUse > 0) {
        throw StateError('Stock history is missing an earlier receipt.');
      }
    }
  }
  var remaining = takeG;
  final allocation = <SourceLot>[];
  for (final lot in queue) {
    if (remaining <= 0) break;
    final quantity = lot.quantityG < remaining ? lot.quantityG : remaining;
    allocation.add(
      SourceLot(
        id: lot.id,
        receivedAt: lot.receivedAt,
        supplier: lot.supplier,
        quantityG: quantity,
      ),
    );
    remaining -= quantity;
  }
  if (remaining > 0) throw StateError('Not enough beans remain on the rack.');
  return allocation;
}

int expectedFinishedWeightG(int count120, int count75) =>
    count120 * 120 + count75 * 75;
