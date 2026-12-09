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
    this.finalWeightG,
    this.completedAt,
    this.stockMovementId,
  });

  final String id;
  final String userId;
  final int wetWeightG;
  final Timestamp startedAt;
  final int durationHours;
  final Timestamp endsAt;
  final FermentationStatus status;
  final int? finalWeightG;
  final Timestamp? completedAt;
  final String? stockMovementId;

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
      finalWeightG: data['finalWeightG'] as int?,
      completedAt: data['completedAt'] as Timestamp?,
      stockMovementId: data['stockMovementId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'wetWeightG': wetWeightG,
    'startedAt': startedAt,
    'durationHours': durationHours,
    'endsAt': endsAt,
    'status': status.wireValue,
    'finalWeightG': finalWeightG,
    'completedAt': completedAt,
    'stockMovementId': stockMovementId,
  };
}
