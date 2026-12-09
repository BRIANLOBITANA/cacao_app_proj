import 'package:cloud_firestore/cloud_firestore.dart';

class HarvestRecord {
  const HarvestRecord({
    required this.id,
    this.supplierId,
    required this.periodMonth,
    required this.weightG,
    required this.recordedBy,
    required this.recordedAt,
  });

  final String id;
  final String? supplierId;
  final String periodMonth;
  final int weightG;
  final String recordedBy;
  final Timestamp recordedAt;

  factory HarvestRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return HarvestRecord(
      id: snapshot.id,
      supplierId: data['supplierId'] as String?,
      periodMonth: data['periodMonth'] as String,
      weightG: data['weightG'] as int,
      recordedBy: data['recordedBy'] as String,
      recordedAt: data['recordedAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'supplierId': supplierId,
    'periodMonth': periodMonth,
    'weightG': weightG,
    'recordedBy': recordedBy,
    'recordedAt': recordedAt,
  };
}
