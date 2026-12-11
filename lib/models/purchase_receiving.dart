import 'package:cloud_firestore/cloud_firestore.dart';

/// One accepted delivery against a purchase receipt.
class PurchaseReceiving {
  const PurchaseReceiving({
    required this.id,
    required this.quantity,
    required this.recordedBy,
    required this.receivedAt,
    required this.note,
    this.fermentationBatchId,
    this.purchaseWeightG,
    this.varianceG,
    this.varianceType,
    this.discrepancyStatus,
    this.discrepancyNote,
    this.resolvedBy,
    this.resolvedAt,
    this.beanType,
    this.supplierId,
    this.storageLocation,
    this.storageBatchId,
  });

  final String id;
  final int quantity;
  final String recordedBy;
  final Timestamp receivedAt;
  final String note;
  final String? fermentationBatchId;
  final int? purchaseWeightG;
  final int? varianceG;
  final String? varianceType;
  final String? discrepancyStatus;
  final String? discrepancyNote;
  final String? resolvedBy;
  final Timestamp? resolvedAt;
  final String? beanType;
  final String? supplierId;
  final String? storageLocation;
  final String? storageBatchId;

  /// The first gram of wet excess is accepted as weighing tolerance.
  static String classifyVariance(int grams, {required bool wet}) {
    if (grams < 0) return 'shortage';
    return grams <= (wet ? 1 : 0) ? 'match' : 'excess';
  }

  factory PurchaseReceiving.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return PurchaseReceiving(
      id: snapshot.id,
      quantity: data['quantity'] as int,
      recordedBy: data['recordedBy'] as String,
      receivedAt: data['receivedAt'] as Timestamp,
      note: data['note'] as String,
      fermentationBatchId: data['fermentationBatchId'] as String?,
      purchaseWeightG: data['purchaseWeightG'] as int?,
      varianceG: data['varianceG'] as int?,
      varianceType: data['varianceType'] as String?,
      discrepancyStatus: data['discrepancyStatus'] as String?,
      discrepancyNote: data['discrepancyNote'] as String?,
      resolvedBy: data['resolvedBy'] as String?,
      resolvedAt: data['resolvedAt'] as Timestamp?,
      beanType: data['beanType'] as String?,
      supplierId: data['supplierId'] as String?,
      storageLocation: data['storageLocation'] as String?,
      storageBatchId: data['storageBatchId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'quantity': quantity,
    'recordedBy': recordedBy,
    'receivedAt': receivedAt,
    'note': note,
    if (fermentationBatchId != null) 'fermentationBatchId': fermentationBatchId,
    if (purchaseWeightG != null) 'purchaseWeightG': purchaseWeightG,
    if (varianceG != null) 'varianceG': varianceG,
    if (varianceType != null) 'varianceType': varianceType,
    if (discrepancyStatus != null) 'discrepancyStatus': discrepancyStatus,
    if (discrepancyNote != null) 'discrepancyNote': discrepancyNote,
    if (resolvedBy != null) 'resolvedBy': resolvedBy,
    if (resolvedAt != null) 'resolvedAt': resolvedAt,
    if (beanType != null) 'beanType': beanType,
    if (supplierId != null) 'supplierId': supplierId,
    if (storageLocation != null) 'storageLocation': storageLocation,
    if (storageBatchId != null) 'storageBatchId': storageBatchId,
  };
}
