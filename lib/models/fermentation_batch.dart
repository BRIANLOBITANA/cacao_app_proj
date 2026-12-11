import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class FermentationBatch {
  const FermentationBatch({
    required this.id,
    required this.userId,
    required this.wetWeightG,
    required this.startedAt,
    required this.durationHours,
    required this.endsAt,
    required this.status,
    this.supplier,
    this.purchaseRef,
    this.receiptPath,
    this.boxNumber,
    this.purchaseWeightG,
    this.varianceG,
    this.fermentedRack,
    this.finalWeightG,
    this.completedAt,
    this.stockMovementId,
    this.dryingRunId,
    this.batchCode,
    this.legacyReceiving = false,
    this.isDemo = false,
  });

  final String id;
  final String userId;
  final int wetWeightG;
  final Timestamp startedAt;
  final int durationHours;
  final Timestamp endsAt;
  final FermentationStatus status;
  final String? supplier;
  final String? purchaseRef;
  final String? receiptPath;
  final String? boxNumber;
  final int? purchaseWeightG;
  final int? varianceG;
  final String? fermentedRack;
  final int? finalWeightG;
  final Timestamp? completedAt;
  final String? stockMovementId;
  final String? dryingRunId;
  final String? batchCode;
  final bool legacyReceiving;
  final bool isDemo;

  String get displayCode {
    if (batchCode != null && batchCode!.isNotEmpty) return batchCode!;
    final day = startedAt.toDate().toLocal();
    final date =
        '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    return '$date · ${id.length <= 4 ? id : id.substring(id.length - 4)}';
  }

  String stageAt(DateTime now) => status == FermentationStatus.done
      ? 'Done'
      : endsAt.toDate().isAfter(now)
      ? 'Fermenting'
      : 'Ready';

  int get displayWeightG => status == FermentationStatus.done
      ? finalWeightG ?? wetWeightG
      : wetWeightG;

  factory FermentationBatch.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return FermentationBatch(
      id: snapshot.id,
      userId: data['userId'] as String,
      wetWeightG: data['wetWeightG'] as int,
      startedAt: data['startedAt'] as Timestamp,
      durationHours: data['durationHours'] as int,
      endsAt: data['endsAt'] as Timestamp,
      status: FermentationStatus.values.byWireValue(data['status'] as String),
      supplier: data['supplier'] as String?,
      purchaseRef: data['purchaseRef'] as String?,
      receiptPath: data['receiptPath'] as String?,
      boxNumber: data['boxNumber'] as String?,
      purchaseWeightG: data['purchaseWeightG'] as int?,
      varianceG: data['varianceG'] as int?,
      fermentedRack: data['fermentedRack'] as String?,
      finalWeightG: data['finalWeightG'] as int?,
      completedAt: data['completedAt'] as Timestamp?,
      stockMovementId: data['stockMovementId'] as String?,
      dryingRunId: data['dryingRunId'] as String?,
      batchCode: data['batchCode'] as String?,
      legacyReceiving: data['legacyReceiving'] == true,
      isDemo: data['isDemo'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'wetWeightG': wetWeightG,
    'startedAt': startedAt,
    'durationHours': durationHours,
    'endsAt': endsAt,
    'status': status.wireValue,
    if (supplier != null) 'supplier': supplier,
    if (purchaseRef != null) 'purchaseRef': purchaseRef,
    if (receiptPath != null) 'receiptPath': receiptPath,
    if (boxNumber != null) 'boxNumber': boxNumber,
    if (purchaseWeightG != null) 'purchaseWeightG': purchaseWeightG,
    if (varianceG != null) 'varianceG': varianceG,
    if (fermentedRack != null) 'fermentedRack': fermentedRack,
    'finalWeightG': finalWeightG,
    'completedAt': completedAt,
    'stockMovementId': stockMovementId,
    if (dryingRunId != null) 'dryingRunId': dryingRunId,
    if (batchCode != null) 'batchCode': batchCode,
    if (legacyReceiving) 'legacyReceiving': true,
    if (isDemo) 'isDemo': true,
  };
}
