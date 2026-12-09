import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fermentation_batch.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';

class InventoryRepository {
  const InventoryRepository(this._firestore);

  final FirebaseFirestore _firestore;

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
