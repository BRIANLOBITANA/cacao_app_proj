import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class StockMovement {
  const StockMovement({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.userId,
    required this.type,
    required this.quantity,
    required this.reason,
    this.receiptPath,
    this.receivingId,
    this.storageBatchId,
    this.purchaseTotal,
    this.batchCode,
    this.fermentationBatchId,
    this.reversalOf,
    this.stockCountId,
    this.productionRunId,
    this.dryingRunId,
    this.isDemo = false,
    required this.createdAt,
  });

  final String id;
  final String itemId;
  final String itemName;
  final String userId;
  final StockMovementType type;
  final int quantity;
  final String reason;
  final String? receiptPath;
  final String? receivingId;
  final String? storageBatchId;
  final int? purchaseTotal;
  final String? batchCode;
  final String? fermentationBatchId;
  final String? reversalOf;
  final String? stockCountId;
  final String? productionRunId;
  final String? dryingRunId;
  final bool isDemo;
  final Timestamp createdAt;

  factory StockMovement.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return StockMovement(
      id: snapshot.id,
      itemId: data['itemId'] as String,
      itemName: data['itemName'] as String,
      userId: data['userId'] as String,
      type: StockMovementType.values.byWireValue(data['type'] as String),
      quantity: data['quantity'] as int,
      reason: data['reason'] as String,
      receiptPath: data['receiptPath'] as String?,
      receivingId: data['receivingId'] as String?,
      storageBatchId: data['storageBatchId'] as String?,
      purchaseTotal: data['purchaseTotal'] as int?,
      batchCode: data['batchCode'] as String?,
      fermentationBatchId: data['fermentationBatchId'] as String?,
      reversalOf: data['reversalOf'] as String?,
      stockCountId: data['stockCountId'] as String?,
      productionRunId: data['productionRunId'] as String?,
      dryingRunId: data['dryingRunId'] as String?,
      isDemo: data['isDemo'] as bool? ?? false,
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'itemId': itemId,
    'itemName': itemName,
    'userId': userId,
    'type': type.wireValue,
    'quantity': quantity,
    'reason': reason,
    'receiptPath': receiptPath,
    if (receivingId != null) 'receivingId': receivingId,
    if (storageBatchId != null) 'storageBatchId': storageBatchId,
    if (purchaseTotal != null) 'purchaseTotal': purchaseTotal,
    if (batchCode != null) 'batchCode': batchCode,
    if (fermentationBatchId != null) 'fermentationBatchId': fermentationBatchId,
    if (reversalOf != null) 'reversalOf': reversalOf,
    if (stockCountId != null) 'stockCountId': stockCountId,
    if (productionRunId != null) 'productionRunId': productionRunId,
    if (dryingRunId != null) 'dryingRunId': dryingRunId,
    if (isDemo) 'isDemo': true,
    'createdAt': createdAt,
  };
}
