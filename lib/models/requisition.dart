import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class Requisition {
  const Requisition({
    required this.id,
    required this.requisitionNo,
    required this.triggerType,
    required this.preparedBy,
    required this.preparedByName,
    required this.status,
    required this.notes,
    required this.createdAt,
    this.itemIds,
    this.revision = 0,
  });

  final String id;
  final String requisitionNo;
  final RequisitionTriggerType triggerType;
  final String preparedBy;
  final String preparedByName;
  final RequisitionStatus status;
  final String notes;
  final Timestamp createdAt;
  final List<String>? itemIds;
  final int revision;

  factory Requisition.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Requisition(
      id: snapshot.id,
      requisitionNo: data['requisitionNo'] as String,
      triggerType: RequisitionTriggerType.values.byWireValue(
        data['triggerType'] as String,
      ),
      preparedBy: data['preparedBy'] as String,
      preparedByName: data['preparedByName'] as String,
      status: RequisitionStatus.values.byWireValue(data['status'] as String),
      notes: data['notes'] as String,
      createdAt: data['createdAt'] as Timestamp,
      itemIds: (data['itemIds'] as List?)?.cast<String>(),
      revision: data['revision'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'requisitionNo': requisitionNo,
    'triggerType': triggerType.wireValue,
    'preparedBy': preparedBy,
    'preparedByName': preparedByName,
    'status': status.wireValue,
    'notes': notes,
    'createdAt': createdAt,
    if (itemIds != null) 'itemIds': itemIds,
    if (revision != 0) 'revision': revision,
  };
}
