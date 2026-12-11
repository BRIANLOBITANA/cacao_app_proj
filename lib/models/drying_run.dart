import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class DryingRun {
  const DryingRun({
    required this.id,
    required this.userId,
    required this.status,
    required this.startedAt,
    required this.fermentedItemId,
    required this.inputWeightG,
    this.completedAt,
    this.driedItemId,
    this.outputWeightG,
    this.movementIds = const [],
    this.sourceBatchId,
    this.rackNumber,
    this.supplier,
    this.wetWeightG,
    this.dueAt,
    this.rainExtensionDays = 0,
    this.rainNote,
    this.isDemo = false,
  });

  final String id, userId, fermentedItemId;
  final DryingStatus status;
  final Timestamp startedAt;
  final int inputWeightG;
  final Timestamp? completedAt;
  final String? driedItemId;
  final int? outputWeightG;
  final List<String> movementIds;
  final String? sourceBatchId;
  final String? rackNumber;
  final String? supplier;
  final int? wetWeightG;
  final Timestamp? dueAt;
  final int rainExtensionDays;
  final String? rainNote;
  final bool isDemo;
  int? get weightLossG =>
      outputWeightG == null ? null : inputWeightG - outputWeightG!;

  factory DryingRun.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return DryingRun(
      id: snapshot.id,
      userId: data['userId'] as String,
      status: DryingStatus.values.byWireValue(data['status'] as String),
      startedAt: data['startedAt'] as Timestamp,
      fermentedItemId: data['fermentedItemId'] as String,
      inputWeightG: data['inputWeightG'] as int,
      completedAt: data['completedAt'] as Timestamp?,
      driedItemId: data['driedItemId'] as String?,
      outputWeightG: data['outputWeightG'] as int?,
      movementIds: List<String>.from(data['movementIds'] as List? ?? const []),
      sourceBatchId: data['sourceBatchId'] as String?,
      rackNumber: data['rackNumber'] as String?,
      supplier: data['supplier'] as String?,
      wetWeightG: data['wetWeightG'] as int?,
      dueAt: data['dueAt'] as Timestamp?,
      rainExtensionDays: data['rainExtensionDays'] as int? ?? 0,
      rainNote: data['rainNote'] as String?,
      isDemo: data['isDemo'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'status': status.wireValue,
    'startedAt': startedAt,
    'fermentedItemId': fermentedItemId,
    'inputWeightG': inputWeightG,
    if (completedAt != null) 'completedAt': completedAt,
    if (driedItemId != null) 'driedItemId': driedItemId,
    if (outputWeightG != null) 'outputWeightG': outputWeightG,
    'movementIds': movementIds,
    if (sourceBatchId != null) 'sourceBatchId': sourceBatchId,
    if (rackNumber != null) 'rackNumber': rackNumber,
    if (supplier != null) 'supplier': supplier,
    if (wetWeightG != null) 'wetWeightG': wetWeightG,
    if (dueAt != null) 'dueAt': dueAt,
    if (sourceBatchId != null) 'rainExtensionDays': rainExtensionDays,
    if (rainNote != null) 'rainNote': rainNote,
    if (isDemo) 'isDemo': true,
  };
}
