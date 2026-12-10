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
    if (isDemo) 'isDemo': true,
  };
}
