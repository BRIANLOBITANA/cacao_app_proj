import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fermentation_batch.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';
import '../models/stock_count.dart';
import '../models/production_run.dart';
import '../models/drying_run.dart';
import '../models/assignment_receipt.dart';
import '../models/firestore_enums.dart';
import 'activity_log_service.dart';
import 'alerts_repository.dart';
import '../features/inventory/product_match.dart';

class InventoryRepository {
  const InventoryRepository(this._firestore);

  final FirebaseFirestore _firestore;

  void addPurchasedStockToBatch(
    WriteBatch batch,
    String requisitionId,
    String assignmentId,
    AssignmentReceipt receipt,
    String receivingId,
    int quantity,
    String userId, {
    String? storageBatchId,
  }) {
    final now = Timestamp.now();
    if (quantity <= 0) throw ArgumentError('Quantity must be positive.');
    final receiptPath =
        'requisitions/$requisitionId/assignments/$assignmentId/receipts/${receipt.id}';
    final movement = stockMovements.doc(
      'purchase_${assignmentId}_$receivingId',
    );
    batch.set(
      movement,
      StockMovement(
        id: movement.id,
        itemId: receipt.itemId,
        itemName: receipt.itemName,
        userId: userId,
        type: StockMovementType.stockIn,
        quantity: quantity,
        reason: 'Received purchase receipt ${receipt.receiptNo}',
        receiptPath: receiptPath,
        receivingId: receivingId,
        storageBatchId: storageBatchId,
        createdAt: now,
      ),
    );
    batch.update(inventoryItems.doc(receipt.itemId), {
      'quantityOnHand': FieldValue.increment(quantity),
      'lastMovementId': movement.id,
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchDryStorage() => _firestore
      .collection('storageBatches')
      .orderBy('receivedAt', descending: true)
      .limit(100)
      .snapshots();

  Stream<List<InventoryItem>> watchCatalog() => inventoryItems
      .orderBy('name')
      .limit(50)
      .snapshots()
      .asyncMap((snapshot) async {
        final items = snapshot.docs.map((doc) => doc.data()).toList();
        if (snapshot.docs.length < 50) return items;
        var cursor = snapshot.docs.last;
        while (true) {
          final page = await inventoryItems
              .orderBy('name')
              .startAfterDocument(cursor)
              .limit(50)
              .get();
          items.addAll(page.docs.map((doc) => doc.data()));
          if (page.docs.length < 50) return items;
          cursor = page.docs.last;
        }
      });

  Stream<InventoryItem?> watchItem(String id) =>
      inventoryItems.doc(id).snapshots().map((snapshot) => snapshot.data());

  Stream<({InventoryItem? item, bool pending})> watchItemState(String id) =>
      inventoryItems
          .doc(id)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => (
              item: snapshot.data(),
              pending: snapshot.metadata.hasPendingWrites,
            ),
          );

  Stream<List<StockMovement>> watchItemMovements(String id) => stockMovements
      .where('itemId', isEqualTo: id)
      .orderBy('createdAt', descending: true)
      .limit(5)
      .snapshots()
      .map((snapshot) {
        final entries = snapshot.docs.map((doc) => doc.data()).toList();
        entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return entries;
      });

  Future<List<StockMovement>> loadItemMovements(
    String itemId, {
    StockMovementType? type,
    StockMovement? after,
  }) async {
    Query<StockMovement> query = stockMovements.where(
      'itemId',
      isEqualTo: itemId,
    );
    if (type != null) query = query.where('type', isEqualTo: type.wireValue);
    query = query
        .orderBy('createdAt', descending: true)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(20);
    if (after != null) query = query.startAfter([after.createdAt, after.id]);
    final page = await query.get();
    return page.docs.map((doc) => doc.data()).toList();
  }

  Stream<List<FermentationBatch>> watchAllBatches() => fermentationBatches
      .orderBy('startedAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Stream<List<FermentationBatch>> watchActiveBatches({int limit = 50}) =>
      fermentationBatches
          .where('status', isEqualTo: FermentationStatus.fermenting.wireValue)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
            final batches = snapshot.docs.map((doc) => doc.data()).toList();
            if (snapshot.docs.length < limit) {
              batches.sort((a, b) => a.endsAt.compareTo(b.endsAt));
              return batches;
            }
            var cursor = snapshot.docs.last;
            while (true) {
              final page = await fermentationBatches
                  .where(
                    'status',
                    isEqualTo: FermentationStatus.fermenting.wireValue,
                  )
                  .startAfterDocument(cursor)
                  .limit(limit)
                  .get();
              batches.addAll(page.docs.map((doc) => doc.data()));
              if (page.docs.length < limit) {
                batches.sort((a, b) => a.endsAt.compareTo(b.endsAt));
                return batches;
              }
              cursor = page.docs.last;
            }
          });

  Future<List<FermentationBatch>> loadBatches({bool activeOnly = false}) async {
    final result = <FermentationBatch>[];
    QueryDocumentSnapshot<FermentationBatch>? cursor;
    do {
      Query<FermentationBatch> query = activeOnly
          ? fermentationBatches
                .where(
                  'status',
                  isEqualTo: FermentationStatus.fermenting.wireValue,
                )
                .limit(50)
          : fermentationBatches
                .orderBy('startedAt', descending: true)
                .limit(50);
      if (cursor != null) query = query.startAfterDocument(cursor);
      final page = await query.get();
      result.addAll(page.docs.map((doc) => doc.data()));
      if (page.docs.length < 50) {
        if (activeOnly) result.sort((a, b) => a.endsAt.compareTo(b.endsAt));
        return result;
      }
      cursor = page.docs.last;
    } while (true);
  }

  Stream<({FermentationBatch? batch, bool pending})> watchBatchState(
    String id,
  ) => fermentationBatches
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => (
          batch: snapshot.data(),
          pending: snapshot.metadata.hasPendingWrites,
        ),
      );

  Future<void> createItem(InventoryItem item, {String? userId}) async {
    if (item.id.trim().isEmpty ||
        item.quantityOnHand != 0 ||
        item.reorderLevel < 0) {
      throw ArgumentError('Enter an item code and a valid reorder point.');
    }
    await _firestore.runTransaction((transaction) async {
      final reference = inventoryItems.doc(item.id);
      if ((await transaction.get(reference)).exists) {
        throw StateError('This item code is already in use.');
      }
      transaction.set(reference, item);
      if (userId != null && userId.isNotEmpty) {
        ActivityLogService(_firestore).addToTransaction(
          transaction,
          userId: userId,
          action: 'create',
          entityType: 'inventoryItem',
          entityId: item.id,
          description: 'Added inventory item ${item.name} (${item.id}).',
        );
      }
    });
  }

  /// Add the standard dried-bean stock definition once, without changing stock.
  Future<void> ensureDriedBeansItem({required String userId}) async {
    final existing = await inventoryItems
        .where('variant', isEqualTo: InventoryVariant.dried.wireValue)
        .get(const GetOptions(source: Source.server));
    if (existing.docs.any((doc) {
      final item = doc.data();
      return item.category == InventoryCategory.bean &&
          item.unit == InventoryUnit.g &&
          !item.isDemo;
    })) {
      return;
    }
    try {
      await createItem(
        const InventoryItem(
          id: 'operational_dried_beans',
          name: 'Dried cacao beans',
          category: InventoryCategory.bean,
          variant: InventoryVariant.dried,
          unit: InventoryUnit.g,
          quantityOnHand: 0,
          reorderLevel: 0,
        ),
        userId: userId,
      );
    } on StateError {
      // Another administrator may have created the same standard item.
      final item = await getInventoryItem('operational_dried_beans');
      if (item == null ||
          item.category != InventoryCategory.bean ||
          item.variant != InventoryVariant.dried ||
          item.unit != InventoryUnit.g) {
        rethrow;
      }
    }
  }

  Future<void> updateReorderLevel(
    String id,
    int level, {
    String? itemName,
    String? userId,
  }) async {
    if (level < 0) throw ArgumentError('Reorder point cannot be negative.');
    final batch = _firestore.batch();
    batch.update(inventoryItems.doc(id), {'reorderLevel': level});
    if (userId != null && userId.isNotEmpty) {
      ActivityLogService(_firestore).addToBatch(
        batch,
        userId: userId,
        action: 'update',
        entityType: 'inventoryItem',
        entityId: id,
        description: 'Updated reorder point for ${itemName ?? id} to $level.',
      );
    }
    await batch.commit();
  }

  Future<String> recordMovement({
    required InventoryItem item,
    required String userId,
    required StockMovementType type,
    required int quantity,
    required String reason,
  }) async {
    if (quantity <= 0 || reason.trim().isEmpty) {
      throw ArgumentError('Enter a positive quantity and reason.');
    }
    if (type == StockMovementType.stockOut && item.quantityOnHand < quantity) {
      throw StateError('Insufficient stock. Refresh the item and try again.');
    }
    final movement = stockMovements.doc();
    final delta = type == StockMovementType.stockIn ? quantity : -quantity;
    final newQuantity = item.quantityOnHand + delta;
    final now = Timestamp.now();
    final batch = _firestore.batch();
    batch.set(
      movement,
      StockMovement(
        id: movement.id,
        itemId: item.id,
        itemName: item.name,
        userId: userId,
        type: type,
        quantity: quantity,
        reason: reason.trim(),
        createdAt: now,
      ),
    );
    batch.update(inventoryItems.doc(item.id), {
      'quantityOnHand': FieldValue.increment(delta),
      'lastMovementId': movement.id,
    });
    ActivityLogService(_firestore).addToBatch(
      batch,
      userId: userId,
      action: type == StockMovementType.stockIn ? 'stock_in' : 'stock_out',
      entityType: 'inventoryItem',
      entityId: item.id,
      description:
          '${type == StockMovementType.stockIn ? 'Received' : 'Dispatched'} ${_formatQty(quantity, item.unit)} of ${item.name} (${reason.trim()}).',
      createdAt: now,
    );
    if (newQuantity <= item.reorderLevel) {
      AlertsRepository(_firestore).addToBatch(
        batch,
        userId: userId,
        type: AlertType.lowStock,
        title: newQuantity == 0
            ? 'Out of stock: ${item.name}'
            : 'Low stock: ${item.name}',
        message:
            '${item.name} is at ${_formatQty(newQuantity, item.unit)} (reorder level ${_formatQty(item.reorderLevel, item.unit)}).',
        targetType: 'inventoryItem',
        targetId: item.id,
        createdAt: now,
      );
    }
    await batch.commit();
    return movement.id;
  }

  Future<void> reverseMovement(String movementId, String userId) async {
    final original = await getStockMovement(movementId);
    if (original == null) throw StateError('Movement no longer exists.');
    if (original.userId != userId ||
        original.reversalOf != null ||
        original.receiptPath != null ||
        original.fermentationBatchId != null) {
      throw StateError('This movement cannot be undone.');
    }
    final item = await getInventoryItem(original.itemId);
    if (item == null) throw StateError('Item no longer exists.');
    final reverseType = original.type == StockMovementType.stockIn
        ? StockMovementType.stockOut
        : StockMovementType.stockIn;
    if (reverseType == StockMovementType.stockOut &&
        item.quantityOnHand < original.quantity) {
      throw StateError('Undo would take stock below zero.');
    }
    final id = 'undo_$movementId';
    final delta = reverseType == StockMovementType.stockIn
        ? original.quantity
        : -original.quantity;
    final now = Timestamp.now();
    final write = _firestore.batch();
    write.set(
      stockMovements.doc(id),
      StockMovement(
        id: id,
        itemId: item.id,
        itemName: item.name,
        userId: userId,
        type: reverseType,
        quantity: original.quantity,
        reason: 'Undo of movement',
        reversalOf: movementId,
        createdAt: now,
      ),
    );
    write.update(inventoryItems.doc(item.id), {
      'quantityOnHand': FieldValue.increment(delta),
      'lastMovementId': id,
    });
    ActivityLogService(_firestore).addToBatch(
      write,
      userId: userId,
      action: 'undo',
      entityType: 'inventoryItem',
      entityId: item.id,
      description:
          'Reversed ${_formatQty(original.quantity, item.unit)} of ${item.name}.',
      createdAt: now,
    );
    await write.commit();
  }

  Future<void> reconcileCount({
    required InventoryItem item,
    required String userId,
    required int countedQuantity,
    String? investigationNote,
  }) async {
    if (countedQuantity < 0) throw ArgumentError('Count cannot be negative.');
    final delta = countedQuantity - item.quantityOnHand;
    final note = investigationNote?.trim();
    if (delta != 0 && (note == null || note.isEmpty || note.length > 500)) {
      throw ArgumentError(
        'Explain the count difference in 500 characters or fewer.',
      );
    }
    final countRef = stockCounts.doc();
    final movementId = 'count_${countRef.id}';
    final now = Timestamp.now();
    final write = _firestore.batch();
    write.set(
      countRef,
      StockCount(
        id: countRef.id,
        itemId: item.id,
        userId: userId,
        countedAt: now,
        systemQuantity: item.quantityOnHand,
        countedQuantity: countedQuantity,
        investigationNote: delta == 0 ? null : note,
        adjustmentMovementId: delta == 0 ? null : movementId,
      ),
    );
    if (delta != 0) {
      write.set(
        stockMovements.doc(movementId),
        StockMovement(
          id: movementId,
          itemId: item.id,
          itemName: item.name,
          userId: userId,
          type: delta > 0
              ? StockMovementType.stockIn
              : StockMovementType.stockOut,
          quantity: delta.abs(),
          reason: 'Stock count adjustment',
          stockCountId: countRef.id,
          createdAt: now,
        ),
      );
      write.update(inventoryItems.doc(item.id), {
        'quantityOnHand': FieldValue.increment(delta),
        'lastMovementId': movementId,
      });
      ActivityLogService(_firestore).addToBatch(
        write,
        userId: userId,
        action: 'count',
        entityType: 'stockCount',
        entityId: countRef.id,
        description:
            'Counted ${item.name}: ${_formatQty(countedQuantity, item.unit)}.',
        createdAt: now,
      );
    }
    await write.commit();
  }

  Future<String> recordProductionRun({
    required String userId,
    required InventoryItem beans,
    required int beansG,
    required InventoryItem pouches,
    required int pouchCount,
    required InventoryItem stickers,
    required int stickerCount,
    required InventoryItem tablea,
    required int tableaCount,
  }) async {
    final mismatch = productionMismatch(
      tablea: tablea,
      pouches: pouches,
      stickers: stickers,
      tableaCount: tableaCount,
      pouchCount: pouchCount,
      stickerCount: stickerCount,
    );
    if (mismatch != null) throw ArgumentError(mismatch);
    if (beans.category != InventoryCategory.bean ||
        beans.variant != InventoryVariant.dried ||
        beans.unit != InventoryUnit.g ||
        pouches.variant != InventoryVariant.pouch ||
        pouches.unit != InventoryUnit.pcs ||
        stickers.variant != InventoryVariant.sticker ||
        stickers.unit != InventoryUnit.pcs ||
        tablea.category != InventoryCategory.tablea ||
        tablea.unit != InventoryUnit.pcs ||
        {beans.id, pouches.id, stickers.id, tablea.id}.length != 4 ||
        beansG <= 0 ||
        pouchCount <= 0 ||
        stickerCount <= 0 ||
        tableaCount <= 0 ||
        beansG > beans.quantityOnHand ||
        pouchCount > pouches.quantityOnHand ||
        stickerCount > stickers.quantityOnHand) {
      throw ArgumentError(
        'Select valid items and quantities within available stock.',
      );
    }
    final runRef = productionRuns.doc();
    final ids = [
      '${runRef.id}_beans',
      '${runRef.id}_pouches',
      '${runRef.id}_stickers',
      '${runRef.id}_tablea',
    ];
    final now = Timestamp.now();
    final write = _firestore.batch();
    final run = ProductionRun(
      id: runRef.id,
      userId: userId,
      createdAt: now,
      driedBeanItemId: beans.id,
      driedBeanWeightG: beansG,
      pouchItemId: pouches.id,
      pouchCount: pouchCount,
      stickerItemId: stickers.id,
      stickerCount: stickerCount,
      tableaItemId: tablea.id,
      tableaCount: tableaCount,
      movementIds: ids,
    );
    write.set(runRef, run);
    final lines = [
      (beans, beansG, StockMovementType.stockOut),
      (pouches, pouchCount, StockMovementType.stockOut),
      (stickers, stickerCount, StockMovementType.stockOut),
      (tablea, tableaCount, StockMovementType.stockIn),
    ];
    for (var i = 0; i < lines.length; i++) {
      final (item, amount, type) = lines[i];
      write.set(
        stockMovements.doc(ids[i]),
        StockMovement(
          id: ids[i],
          itemId: item.id,
          itemName: item.name,
          userId: userId,
          type: type,
          quantity: amount,
          reason: 'Production run ${runRef.id}',
          productionRunId: runRef.id,
          createdAt: now,
        ),
      );
      write.update(inventoryItems.doc(item.id), {
        'quantityOnHand': FieldValue.increment(
          type == StockMovementType.stockIn ? amount : -amount,
        ),
        'lastMovementId': ids[i],
      });
      final balance =
          item.quantityOnHand +
          (type == StockMovementType.stockIn ? amount : -amount);
      if (balance <= item.reorderLevel) {
        AlertsRepository(_firestore).addToBatch(
          write,
          userId: userId,
          type: AlertType.lowStock,
          title: balance == 0
              ? 'Out of stock: ${item.name}'
              : 'Low stock: ${item.name}',
          message:
              '${item.name} is at ${_formatQty(balance, item.unit)} '
              '(reorder level ${_formatQty(item.reorderLevel, item.unit)}).',
          targetType: 'inventoryItem',
          targetId: item.id,
          createdAt: now,
        );
      }
    }
    ActivityLogService(_firestore).addToBatch(
      write,
      userId: userId,
      action: 'produce',
      entityType: 'productionRun',
      entityId: runRef.id,
      description: 'Produced $tableaCount pieces of ${tablea.name}.',
      createdAt: now,
    );
    await write.commit();
    return runRef.id;
  }

  Future<String> startDryingRun({
    required String userId,
    required InventoryItem fermented,
    required int inputG,
  }) async {
    if (fermented.category != InventoryCategory.bean ||
        fermented.variant != InventoryVariant.fermented ||
        fermented.unit != InventoryUnit.g ||
        inputG <= 0 ||
        inputG > fermented.quantityOnHand) {
      throw ArgumentError(
        'Select fermented beans and an available input weight.',
      );
    }
    final runRef = dryingRuns.doc();
    final now = Timestamp.now();
    final write = _firestore.batch();
    write.set(
      runRef,
      DryingRun(
        id: runRef.id,
        userId: userId,
        status: DryingStatus.drying,
        startedAt: now,
        fermentedItemId: fermented.id,
        inputWeightG: inputG,
      ),
    );
    ActivityLogService(_firestore).addToBatch(
      write,
      userId: userId,
      action: 'start',
      entityType: 'dryingRun',
      entityId: runRef.id,
      description:
          'Started drying ${_formatQty(inputG, InventoryUnit.g)} of ${fermented.name}.',
      createdAt: now,
    );
    await write.commit();
    return runRef.id;
  }

  Future<void> completeDryingRun({
    required DryingRun run,
    required InventoryItem fermented,
    required InventoryItem dried,
    required int outputG,
    required String userId,
  }) async {
    if (run.status != DryingStatus.drying ||
        run.fermentedItemId != fermented.id ||
        fermented.variant != InventoryVariant.fermented ||
        dried.variant != InventoryVariant.dried ||
        fermented.unit != InventoryUnit.g ||
        dried.unit != InventoryUnit.g ||
        fermented.id == dried.id ||
        outputG <= 0 ||
        outputG > run.inputWeightG ||
        fermented.quantityOnHand < run.inputWeightG) {
      throw ArgumentError(
        'Select valid beans and weights within available stock.',
      );
    }
    final ids = ['${run.id}_input', '${run.id}_output'];
    final now = Timestamp.now();
    final write = _firestore.batch();
    write.update(dryingRuns.doc(run.id), {
      'status': DryingStatus.done.wireValue,
      'completedAt': now,
      'driedItemId': dried.id,
      'outputWeightG': outputG,
      'movementIds': ids,
    });
    for (final (index, item, amount, type) in [
      (0, fermented, run.inputWeightG, StockMovementType.stockOut),
      (1, dried, outputG, StockMovementType.stockIn),
    ]) {
      write.set(
        stockMovements.doc(ids[index]),
        StockMovement(
          id: ids[index],
          itemId: item.id,
          itemName: item.name,
          userId: userId,
          type: type,
          quantity: amount,
          reason: 'Drying run ${run.id}',
          dryingRunId: run.id,
          createdAt: now,
        ),
      );
      write.update(inventoryItems.doc(item.id), {
        'quantityOnHand': FieldValue.increment(
          type == StockMovementType.stockIn ? amount : -amount,
        ),
        'lastMovementId': ids[index],
      });
    }
    ActivityLogService(_firestore).addToBatch(
      write,
      userId: userId,
      action: 'complete',
      entityType: 'dryingRun',
      entityId: run.id,
      description:
          'Dried ${_formatQty(run.inputWeightG, InventoryUnit.g)} into ${_formatQty(outputG, InventoryUnit.g)}.',
      createdAt: now,
    );
    await write.commit();
  }

  Future<void> startBatch({
    required String userId,
    required String supplier,
    required String purchaseRef,
    required String boxNumber,
    required int purchaseWeightG,
    required int wetWeightG,
    required int durationHours,
    required String batchCode,
    required DateTime startedAt,
    Future<void> Function(String id, DateTime endsAt)? scheduleNotification,
    Future<void> Function(String id)? cancelNotification,
  }) async {
    final invalidDetails = [
      supplier,
      purchaseRef,
      boxNumber,
    ].any((value) => value.trim().isEmpty || value.trim().length > 120);
    if (invalidDetails ||
        purchaseWeightG <= 0 ||
        wetWeightG <= 0 ||
        durationHours <= 0) {
      throw ArgumentError('Enter positive values.');
    }
    final now = startedAt;
    final createdAt = Timestamp.fromDate(now);
    final reference = fermentationBatches.doc();
    final batch = _firestore.batch();
    batch.set(
      reference,
      FermentationBatch(
        id: reference.id,
        userId: userId,
        supplier: supplier.trim(),
        purchaseRef: purchaseRef.trim(),
        boxNumber: boxNumber.trim(),
        purchaseWeightG: purchaseWeightG,
        varianceG: wetWeightG - purchaseWeightG,
        wetWeightG: wetWeightG,
        startedAt: createdAt,
        durationHours: durationHours,
        endsAt: Timestamp.fromDate(now.add(Duration(hours: durationHours))),
        status: FermentationStatus.fermenting,
        batchCode: batchCode,
      ),
    );
    ActivityLogService(_firestore).addToBatch(
      batch,
      userId: userId,
      action: 'create',
      entityType: 'fermentationBatch',
      entityId: reference.id,
      description:
          'Started $batchCode, Fermenting, ${_formatQty(wetWeightG, InventoryUnit.g)}, ${now.toLocal().toString().substring(0, 10)}.',
      createdAt: createdAt,
    );
    if (scheduleNotification != null) {
      await scheduleNotification(
        reference.id,
        now.add(Duration(hours: durationHours)),
      );
    }
    try {
      await batch.commit();
    } catch (_) {
      await cancelNotification?.call(reference.id);
      rethrow;
    }
  }

  Future<void> completeBatch({
    required String batchId,
    required InventoryItem destination,
    required String userId,
    required int finalWeightG,
    required FermentationBatch source,
    required String fermentedRack,
  }) async {
    final rack = fermentedRack.trim();
    if (rack.isEmpty || rack.length > 120) {
      throw ArgumentError('Enter a fermented-bean rack of up to 120 characters.');
    }
    if (finalWeightG <= 0 ||
        destination.category != InventoryCategory.bean ||
        destination.variant != InventoryVariant.fermented ||
        destination.unit != InventoryUnit.g) {
      throw ArgumentError(
        'Select fermented beans in grams and enter a positive weight.',
      );
    }
    if (source.id != batchId ||
        source.status != FermentationStatus.fermenting) {
      throw StateError('Batch is already complete or missing.');
    }
    {
      final batchReference = fermentationBatches.doc(batchId);
      final now = Timestamp.now();
      final movement = stockMovements.doc();
      final write = _firestore.batch();
      write.set(
        movement,
        StockMovement(
          id: movement.id,
          itemId: destination.id,
          itemName: destination.name,
          userId: userId,
          type: StockMovementType.stockIn,
          quantity: finalWeightG,
          reason: 'Fermentation batch $batchId',
          batchCode: source.batchCode,
          fermentationBatchId: batchId,
          createdAt: now,
        ),
      );
      write.update(inventoryItems.doc(destination.id), {
        'quantityOnHand': FieldValue.increment(finalWeightG),
        'lastMovementId': movement.id,
      });
      write.update(batchReference, {
        'status': FermentationStatus.done.wireValue,
        'finalWeightG': finalWeightG,
        'completedAt': now,
        'stockMovementId': movement.id,
        'fermentedRack': rack,
      });
      ActivityLogService(_firestore).addToBatch(
        write,
        userId: userId,
        action: 'complete',
        entityType: 'fermentationBatch',
        entityId: batchId,
        description:
            'Completed ${source.displayCode}, Done, ${_formatQty(finalWeightG, InventoryUnit.g)}, ${source.startedAt.toDate().toLocal().toString().substring(0, 10)} into ${destination.name} at rack $rack.',
        createdAt: now,
      );
      final alert = AlertsRepository(_firestore).buildAlert(
        userId: source.userId,
        type: AlertType.fermentation,
        title: 'Fermentation batch completed',
        message:
            '${source.displayCode}, Done, ${_formatQty(finalWeightG, InventoryUnit.g)}, started ${source.startedAt.toDate().toLocal().toString().substring(0, 10)}. Added to ${destination.name}.',
        targetType: 'inventoryItem',
        targetId: destination.id,
        createdAt: now,
      );
      write.set(AlertsRepository(_firestore).alerts.doc(alert.id), alert);
      await write.commit();
    }
  }

  static String _formatQty(int value, InventoryUnit unit) =>
      unit == InventoryUnit.g
      ? '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 2)} kg'
      : '$value pcs';

  CollectionReference<InventoryItem> get inventoryItems => _firestore
      .collection('inventoryItems')
      .withConverter<InventoryItem>(
        fromFirestore: InventoryItem.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<InventoryItem?> getInventoryItem(String inventoryItemId) async {
    final snapshot = await inventoryItems.doc(inventoryItemId).get();
    return snapshot.data();
  }

  Stream<List<InventoryItem>> watchInventoryItems({int limit = 50}) =>
      inventoryItems
          .orderBy('name')
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  /// Firestore cannot compare two fields in this query. Read bounded pages and
  /// retain the source flag so offline results can be labelled accurately.
  Future<({List<InventoryItem> items, bool cached})> loadCatalog() async {
    final result = <String, InventoryItem>{};
    QueryDocumentSnapshot<InventoryItem>? cursor;
    var cached = false;
    do {
      var query = inventoryItems
          .orderBy('name')
          .orderBy(FieldPath.documentId)
          .limit(50);
      if (cursor != null) query = query.startAfterDocument(cursor);
      final page = await query.get();
      cached |= page.metadata.isFromCache;
      for (final doc in page.docs) {
        result[doc.id] = doc.data();
      }
      if (page.docs.length < 50) break;
      cursor = page.docs.last;
    } while (true);
    return (items: result.values.toList(), cached: cached);
  }

  CollectionReference<StockMovement> get stockMovements => _firestore
      .collection('stockMovements')
      .withConverter<StockMovement>(
        fromFirestore: StockMovement.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<StockMovement?> getStockMovement(String stockMovementId) async {
    final snapshot = await stockMovements.doc(stockMovementId).get();
    return snapshot.data();
  }

  Stream<List<StockMovement>> watchReceiptMovements(String receiptPath) =>
      stockMovements
          .where('receiptPath', isEqualTo: receiptPath)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Stream<List<StockMovement>> watchStockMovements({int limit = 50}) =>
      stockMovements
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<FermentationBatch> get fermentationBatches => _firestore
      .collection('fermentationBatches')
      .withConverter<FermentationBatch>(
        fromFirestore: FermentationBatch.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<FermentationBatch?> getFermentationBatch(
    String fermentationBatchId,
  ) async {
    final snapshot = await fermentationBatches.doc(fermentationBatchId).get();
    return snapshot.data();
  }

  Stream<List<FermentationBatch>> watchFermentationBatches({int limit = 50}) =>
      fermentationBatches
          .orderBy('startedAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<StockCount> get stockCounts => _firestore
      .collection('stockCounts')
      .withConverter(
        fromFirestore: StockCount.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );
  CollectionReference<ProductionRun> get productionRuns => _firestore
      .collection('productionRuns')
      .withConverter(
        fromFirestore: ProductionRun.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );
  CollectionReference<DryingRun> get dryingRuns => _firestore
      .collection('dryingRuns')
      .withConverter(
        fromFirestore: DryingRun.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<StockCount?> getStockCount(String id) async =>
      (await stockCounts.doc(id).get()).data();
  Future<ProductionRun?> getProductionRun(String id) async =>
      (await productionRuns.doc(id).get()).data();
  Future<DryingRun?> getDryingRun(String id) async =>
      (await dryingRuns.doc(id).get()).data();
  Stream<List<StockCount>> watchStockCounts({int limit = 50}) => stockCounts
      .orderBy('countedAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  Stream<List<StockCount>> watchMonthlyCounts(DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return stockCounts
        .where('countedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('countedAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  Stream<List<ProductionRun>> watchProductionRuns({int limit = 50}) =>
      productionRuns
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => s.docs.map((d) => d.data()).toList());
  Stream<List<DryingRun>> watchDryingRuns({int limit = 50}) => dryingRuns
      .orderBy('startedAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());
}
