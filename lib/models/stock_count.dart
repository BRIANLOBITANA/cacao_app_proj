import 'package:cloud_firestore/cloud_firestore.dart';

class StockCount {
  const StockCount({
    required this.id,
    required this.itemId,
    required this.userId,
    required this.countedAt,
    required this.systemQuantity,
    required this.countedQuantity,
    this.investigationNote,
    this.adjustmentMovementId,
    this.isDemo = false,
  });

  final String id;
  final String itemId;
  final String userId;
  final Timestamp countedAt;
  final int systemQuantity;
  final int countedQuantity;
  final String? investigationNote;
  final String? adjustmentMovementId;
  final bool isDemo;
  int get difference => countedQuantity - systemQuantity;

  factory StockCount.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return StockCount(
      id: snapshot.id,
      itemId: data['itemId'] as String,
      userId: data['userId'] as String,
      countedAt: data['countedAt'] as Timestamp,
      systemQuantity: data['systemQuantity'] as int,
      countedQuantity: data['countedQuantity'] as int,
      investigationNote: data['investigationNote'] as String?,
      adjustmentMovementId: data['adjustmentMovementId'] as String?,
      isDemo: data['isDemo'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'itemId': itemId,
    'userId': userId,
    'countedAt': countedAt,
    'systemQuantity': systemQuantity,
    'countedQuantity': countedQuantity,
    'difference': difference,
    if (investigationNote != null) 'investigationNote': investigationNote,
    if (adjustmentMovementId != null)
      'adjustmentMovementId': adjustmentMovementId,
    if (isDemo) 'isDemo': true,
  };
}
