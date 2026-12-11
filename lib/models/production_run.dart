import 'package:cloud_firestore/cloud_firestore.dart';

class ProductionOutput {
  const ProductionOutput({
    required this.count,
    required this.tableaItemId,
    required this.pouchItemId,
    required this.stickerItemId,
  });
  final int count;
  final String tableaItemId, pouchItemId, stickerItemId;

  factory ProductionOutput.fromMap(Map<String, dynamic> data) =>
      ProductionOutput(
        count: data['count'] as int,
        tableaItemId: data['tableaItemId'] as String,
        pouchItemId: data['pouchItemId'] as String,
        stickerItemId: data['stickerItemId'] as String,
      );

  Map<String, dynamic> toMap() => {
    'count': count,
    'tableaItemId': tableaItemId,
    'pouchItemId': pouchItemId,
    'stickerItemId': stickerItemId,
  };
}

class SourceLot {
  const SourceLot({
    required this.id,
    required this.receivedAt,
    required this.supplier,
    required this.quantityG,
  });
  final String id, supplier;
  final Timestamp receivedAt;
  final int quantityG;

  factory SourceLot.fromMap(Map<String, dynamic> data) => SourceLot(
    id: data['id'] as String,
    receivedAt: data['receivedAt'] as Timestamp,
    supplier: data['supplier'] as String,
    quantityG: data['quantityG'] as int,
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'receivedAt': receivedAt,
    'supplier': supplier,
    'quantityG': quantityG,
  };
}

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
    this.status = 'done',
    this.batchCode,
    this.beanVariant,
    this.finishedAt,
    this.outputs = const {},
    this.sourceLots = const [],
    this.requisitionId,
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
  final String status;
  final String? batchCode, beanVariant;
  final Timestamp? finishedAt;
  final Map<String, ProductionOutput> outputs;
  final List<SourceLot> sourceLots;
  final String? requisitionId;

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
      status: data['status'] as String? ?? 'done',
      batchCode: data['batchCode'] as String?,
      beanVariant: data['beanVariant'] as String?,
      finishedAt: data['finishedAt'] as Timestamp?,
      outputs: (data['outputs'] as Map<String, dynamic>? ?? {}).map(
        (key, value) => MapEntry(
          key,
          ProductionOutput.fromMap(Map<String, dynamic>.from(value as Map)),
        ),
      ),
      sourceLots: (data['sourceLots'] as List? ?? const [])
          .map(
            (value) =>
                SourceLot.fromMap(Map<String, dynamic>.from(value as Map)),
          )
          .toList(),
      requisitionId: data['requisitionId'] as String?,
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
    if (batchCode != null) 'batchCode': batchCode,
    if (beanVariant != null) 'beanVariant': beanVariant,
    if (batchCode != null) 'status': status,
    if (finishedAt != null) 'finishedAt': finishedAt,
    if (batchCode != null)
      'outputs': outputs.map((key, value) => MapEntry(key, value.toMap())),
    if (batchCode != null)
      'sourceLots': sourceLots.map((lot) => lot.toMap()).toList(),
    if (requisitionId != null) 'requisitionId': requisitionId,
  };
}
