import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fermentation_batch.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';
import '../models/assignment_receipt.dart';
import '../models/firestore_enums.dart';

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
      final receiptPath =
          'requisitions/$requisitionId/assignments/$assignmentId/receipts/${line.id}';
      final ref = stockMovements.doc('purchase_${assignmentId}_${line.id}');
      batch.set(
        ref,
        StockMovement(
          id: ref.id,
          itemId: line.itemId,
          itemName: line.itemName,
          userId: userId,
          type: StockMovementType.stockIn,
          quantity: line.quantity,
          reason: 'Purchase receipt ${line.receiptNo}',
          receiptPath: receiptPath,
          createdAt: now,
        ),
      );
    }
    for (final entry in totals.entries) {
      batch.update(inventoryItems.doc(entry.key), {
        'quantityOnHand': FieldValue.increment(entry.value),
      });
    }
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
