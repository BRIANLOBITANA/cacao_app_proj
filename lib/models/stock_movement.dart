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
    this.purchaseTotal,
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
  final int? purchaseTotal;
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
      purchaseTotal: data['purchaseTotal'] as int?,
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
    if (purchaseTotal != null) 'purchaseTotal': purchaseTotal,
    'createdAt': createdAt,
  };
}
