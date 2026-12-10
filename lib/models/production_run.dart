import 'package:cloud_firestore/cloud_firestore.dart';

class ProductionRun {
  const ProductionRun({
    required this.id,
    required this.userId,
    required this.createdAt,
    required this.driedBeanItemId,
    required this.driedBeanWeightG,
    required this.pouchItemId,
    required this.pouchCount,
    required this.stickerItemId,
    required this.stickerCount,
    required this.tableaItemId,
    required this.tableaCount,
    required this.movementIds,
    this.isDemo = false,
  });

  final String id,
      userId,
      driedBeanItemId,
      pouchItemId,
      stickerItemId,
      tableaItemId;
  final Timestamp createdAt;
  final int driedBeanWeightG, pouchCount, stickerCount, tableaCount;
  final List<String> movementIds;
  final bool isDemo;

  factory ProductionRun.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return ProductionRun(
      id: snapshot.id,
      userId: data['userId'] as String,
      createdAt: data['createdAt'] as Timestamp,
      driedBeanItemId: data['driedBeanItemId'] as String,
      driedBeanWeightG: data['driedBeanWeightG'] as int,
      pouchItemId: data['pouchItemId'] as String,
      pouchCount: data['pouchCount'] as int,
      stickerItemId: data['stickerItemId'] as String,
      stickerCount: data['stickerCount'] as int,
      tableaItemId: data['tableaItemId'] as String,
      tableaCount: data['tableaCount'] as int,
      movementIds: List<String>.from(data['movementIds'] as List),
      isDemo: data['isDemo'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'createdAt': createdAt,
    'driedBeanItemId': driedBeanItemId,
    'driedBeanWeightG': driedBeanWeightG,
    'pouchItemId': pouchItemId,
    'pouchCount': pouchCount,
    'stickerItemId': stickerItemId,
    'stickerCount': stickerCount,
    'tableaItemId': tableaItemId,
    'tableaCount': tableaCount,
    'movementIds': movementIds,
    if (isDemo) 'isDemo': true,
  };
}
