import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fermentation_batch.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';
import '../models/assignment_receipt.dart';
import '../models/firestore_enums.dart';
import 'activity_log_service.dart';
import 'alerts_repository.dart';

class InventoryRepository {
  const InventoryRepository(this._firestore);

  final FirebaseFirestore _firestore;

  void addPurchasedStockToBatch(
    WriteBatch batch,
    String requisitionId,
    String assignmentId,
    List<AssignmentReceipt> receipts,
    String userId,
  ) {
    final totals = <String, int>{};
    final lastMovements = <String, String>{};
    final now = Timestamp.now();
    for (final line in receipts) {
      if (line.quantity <= 0) {
        throw ArgumentError('Receipt quantities must be positive.');
      }
      totals.update(
        line.itemId,
        (value) => value + line.quantity,
        ifAbsent: () => line.quantity,
      );
      lastMovements[line.itemId] = 'purchase_${assignmentId}_${line.id}';
    }
    for (final line in receipts) {
      final receiptPath =
          'requisitions/$requisitionId/assignments/$assignmentId/receipts/${line.id}';
      final movement = stockMovements.doc('purchase_${assignmentId}_${line.id}');
      batch.set(
        movement,
        StockMovement(
          id: movement.id,
          itemId: line.itemId,
          itemName: line.itemName,
          userId: userId,
          type: StockMovementType.stockIn,
          quantity: line.quantity,
          reason: 'Purchase receipt ${line.receiptNo}',
          receiptPath: receiptPath,
          purchaseTotal: lastMovements[line.itemId] == movement.id
              ? totals[line.itemId]
              : null,
          createdAt: now,
        ),
      );
    }
    for (final entry in totals.entries) {
      batch.update(inventoryItems.doc(entry.key), {
        'quantityOnHand': FieldValue.increment(entry.value),
        'lastMovementId': lastMovements[entry.key],
      });
    }
  }

  Stream<List<InventoryItem>> watchCatalog() => inventoryItems
      .orderBy('name')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Stream<InventoryItem?> watchItem(String id) =>
      inventoryItems.doc(id).snapshots().map((snapshot) => snapshot.data());

  Stream<List<StockMovement>> watchItemMovements(String id) =>
      stockMovements.where('itemId', isEqualTo: id).snapshots().map((snapshot) {
        final entries = snapshot.docs.map((doc) => doc.data()).toList();
        entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return entries;
      });

  Stream<List<FermentationBatch>> watchAllBatches() => fermentationBatches
      .orderBy('startedAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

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
        description:
            'Updated reorder point for ${itemName ?? id} to $level.',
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
        title: newQuantity == 0 ? 'Out of stock: ${item.name}' : 'Low stock: ${item.name}',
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

  Future<void> reconcileCount({
    required InventoryItem item,
    required String userId,
    required int countedQuantity,
  }) async {
    if (countedQuantity < 0) throw ArgumentError('Count cannot be negative.');
    await _firestore.runTransaction((transaction) async {
      final reference = inventoryItems.doc(item.id);
      final current = (await transaction.get(reference)).data();
      if (current == null) throw StateError('Item no longer exists.');
      if (current.quantityOnHand != item.quantityOnHand) {
        throw StateError('Balance changed. Refresh before counting again.');
      }
      final delta = countedQuantity - current.quantityOnHand;
      if (delta == 0) return;
      final now = Timestamp.now();
      final movement = stockMovements.doc();
      transaction.set(
        movement,
        StockMovement(
          id: movement.id,
          itemId: item.id,
          itemName: item.name,
          userId: userId,
          type: delta > 0
              ? StockMovementType.stockIn
              : StockMovementType.stockOut,
          quantity: delta.abs(),
          reason: 'Physical count',
          createdAt: now,
        ),
      );
      transaction.update(reference, {
        'quantityOnHand': countedQuantity,
        'lastMovementId': movement.id,
      });
      ActivityLogService(_firestore).addToTransaction(
        transaction,
        userId: userId,
        action: 'reconcile',
        entityType: 'inventoryItem',
        entityId: item.id,
        description:
            'Reconciled ${item.name} physical count to ${_formatQty(countedQuantity, item.unit)}.',
        createdAt: now,
      );
      if (countedQuantity <= current.reorderLevel) {
        final alert = AlertsRepository(_firestore).buildAlert(
          userId: userId,
          type: AlertType.lowStock,
          title: countedQuantity == 0
              ? 'Out of stock: ${item.name}'
              : 'Low stock: ${item.name}',
          message:
              'Physical count left ${item.name} at ${_formatQty(countedQuantity, item.unit)}.',
          targetType: 'inventoryItem',
          targetId: item.id,
          createdAt: now,
        );
        transaction.set(
          AlertsRepository(_firestore).alerts.doc(alert.id),
          alert,
        );
      }
    });
  }

  Future<void> startBatch({
    required String userId,
    required String supplier,
    required String purchaseRef,
    required String boxNumber,
    required int purchaseWeightG,
    required int wetWeightG,
    required int durationHours,
  }) async {
    final invalidDetails = [supplier, purchaseRef, boxNumber]
        .any((value) => value.trim().isEmpty || value.trim().length > 120);
    if (invalidDetails || purchaseWeightG <= 0 || wetWeightG <= 0 ||
        durationHours <= 0) {
      throw ArgumentError('Enter positive values.');
    }
    final now = DateTime.now();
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
      ),
    );
    ActivityLogService(_firestore).addToBatch(
      batch,
      userId: userId,
      action: 'create',
      entityType: 'fermentationBatch',
      entityId: reference.id,
      description:
          'Started fermentation batch (${_formatQty(wetWeightG, InventoryUnit.g)}, ${durationHours}h).',
      createdAt: createdAt,
    );
    await batch.commit();
  }

  Future<void> completeBatch({
    required String batchId,
    required InventoryItem destination,
    required String userId,
    required int finalWeightG,
  }) async {
    if (finalWeightG <= 0 ||
        destination.category != InventoryCategory.bean ||
        destination.variant != InventoryVariant.fermented ||
        destination.unit != InventoryUnit.g) {
      throw ArgumentError(
        'Select fermented beans in grams and enter a positive weight.',
      );
    }
    await _firestore.runTransaction((transaction) async {
      final batchReference = fermentationBatches.doc(batchId);
      final batch = (await transaction.get(batchReference)).data();
      if (batch == null || batch.status != FermentationStatus.fermenting) {
        throw StateError('Batch is already complete or missing.');
      }
      if ((await transaction.get(inventoryItems.doc(destination.id))).data() ==
          null) {
        throw StateError('Destination item is missing.');
      }
      final now = Timestamp.now();
      final movement = stockMovements.doc();
      transaction.set(
        movement,
        StockMovement(
          id: movement.id,
          itemId: destination.id,
          itemName: destination.name,
          userId: userId,
          type: StockMovementType.stockIn,
          quantity: finalWeightG,
          reason: 'Fermentation batch $batchId',
          createdAt: now,
        ),
      );
      transaction.update(inventoryItems.doc(destination.id), {
        'quantityOnHand': FieldValue.increment(finalWeightG),
        'lastMovementId': movement.id,
      });
      transaction.update(batchReference, {
        'status': FermentationStatus.done.wireValue,
        'finalWeightG': finalWeightG,
        'completedAt': now,
        'stockMovementId': movement.id,
      });
      ActivityLogService(_firestore).addToTransaction(
        transaction,
        userId: userId,
        action: 'complete',
        entityType: 'fermentationBatch',
        entityId: batchId,
        description:
            'Completed fermentation batch into ${destination.name} (${_formatQty(finalWeightG, InventoryUnit.g)}).',
        createdAt: now,
      );
      final alert = AlertsRepository(_firestore).buildAlert(
        userId: batch.userId,
        type: AlertType.fermentation,
        title: 'Fermentation batch completed',
        message:
            '${_formatQty(finalWeightG, InventoryUnit.g)} added to ${destination.name}.',
        targetType: 'inventoryItem',
        targetId: destination.id,
        createdAt: now,
      );
      transaction.set(
        AlertsRepository(_firestore).alerts.doc(alert.id),
        alert,
      );
    });
  }

  static String _formatQty(int value, InventoryUnit unit) => unit == InventoryUnit.g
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
}
