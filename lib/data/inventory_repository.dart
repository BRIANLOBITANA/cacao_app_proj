import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fermentation_batch.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';
import '../models/firestore_enums.dart';

class InventoryRepository {
  const InventoryRepository(this._firestore);

  final FirebaseFirestore _firestore;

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

  Future<void> createItem(InventoryItem item) async {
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
    });
  }

  Future<void> updateReorderLevel(String id, int level) async {
    if (level < 0) throw ArgumentError('Reorder point cannot be negative.');
    await inventoryItems.doc(id).update({'reorderLevel': level});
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
        createdAt: Timestamp.now(),
      ),
    );
    batch.update(inventoryItems.doc(item.id), {
      'quantityOnHand': FieldValue.increment(delta),
      'lastMovementId': movement.id,
    });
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
          createdAt: Timestamp.now(),
        ),
      );
      transaction.update(reference, {
        'quantityOnHand': countedQuantity,
        'lastMovementId': movement.id,
      });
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
    final reference = fermentationBatches.doc();
    await reference.set(
      FermentationBatch(
        id: reference.id,
        userId: userId,
        supplier: supplier.trim(),
        purchaseRef: purchaseRef.trim(),
        boxNumber: boxNumber.trim(),
        purchaseWeightG: purchaseWeightG,
        varianceG: wetWeightG - purchaseWeightG,
        wetWeightG: wetWeightG,
        startedAt: Timestamp.fromDate(now),
        durationHours: durationHours,
        endsAt: Timestamp.fromDate(now.add(Duration(hours: durationHours))),
        status: FermentationStatus.fermenting,
      ),
    );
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
          createdAt: Timestamp.now(),
        ),
      );
      transaction.update(inventoryItems.doc(destination.id), {
        'quantityOnHand': FieldValue.increment(finalWeightG),
        'lastMovementId': movement.id,
      });
      transaction.update(batchReference, {
        'status': FermentationStatus.done.wireValue,
        'finalWeightG': finalWeightG,
        'completedAt': Timestamp.now(),
        'stockMovementId': movement.id,
      });
    });
  }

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
