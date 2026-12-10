import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class RequisitionAssignment {
  const RequisitionAssignment({
    required this.id,
    required this.consolidatorId,
    required this.consolidatorName,
    required this.supplierId,
    required this.supplierName,
    required this.assignedAt,
    required this.status,
    this.receiptIds,
    this.reconciledReceiptIds,
    this.amountIssued,
    this.issuedByName,
    this.issuedRecordedBy,
    this.acknowledgmentReceiptNo,
    this.issuedAt,
    this.amountReturned,
    this.reconciledByName,
    this.reconciledRecordedBy,
    this.reconciledAt,
  });

  final String id;
  final String consolidatorId;
  final String consolidatorName;
  final String supplierId;
  final String supplierName;
  final Timestamp assignedAt;
  final AssignmentStatus status;
  final List<String>? receiptIds;
  final List<String>? reconciledReceiptIds;
  final int? amountIssued;
  final String? issuedByName;
  final String? issuedRecordedBy;
  final String? acknowledgmentReceiptNo;
  final Timestamp? issuedAt;
  final int? amountReturned;
  final String? reconciledByName;
  final String? reconciledRecordedBy;
  final Timestamp? reconciledAt;

  factory RequisitionAssignment.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return RequisitionAssignment(
      id: snapshot.id,
      consolidatorId: data['consolidatorId'] as String,
      consolidatorName: data['consolidatorName'] as String,
      supplierId: data['supplierId'] as String,
      supplierName: data['supplierName'] as String,
      assignedAt: data['assignedAt'] as Timestamp,
      status: AssignmentStatus.values.byWireValue(data['status'] as String),
      receiptIds: (data['receiptIds'] as List?)?.cast<String>(),
      reconciledReceiptIds: (data['reconciledReceiptIds'] as List?)
          ?.cast<String>(),
      amountIssued: data['amountIssued'] as int?,
      issuedByName: data['issuedByName'] as String?,
      issuedRecordedBy: data['issuedRecordedBy'] as String?,
      acknowledgmentReceiptNo: data['acknowledgmentReceiptNo'] as String?,
      issuedAt: data['issuedAt'] as Timestamp?,
      amountReturned: data['amountReturned'] as int?,
      reconciledByName: data['reconciledByName'] as String?,
      reconciledRecordedBy: data['reconciledRecordedBy'] as String?,
      reconciledAt: data['reconciledAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'consolidatorId': consolidatorId,
    'consolidatorName': consolidatorName,
    'supplierId': supplierId,
    'supplierName': supplierName,
    'assignedAt': assignedAt,
    'status': status.wireValue,
    if (receiptIds != null) 'receiptIds': receiptIds,
    if (reconciledReceiptIds != null)
      'reconciledReceiptIds': reconciledReceiptIds,
    'amountIssued': amountIssued,
    'issuedByName': issuedByName,
    'issuedRecordedBy': issuedRecordedBy,
    'acknowledgmentReceiptNo': acknowledgmentReceiptNo,
    'issuedAt': issuedAt,
    'amountReturned': amountReturned,
    'reconciledByName': reconciledByName,
    'reconciledRecordedBy': reconciledRecordedBy,
    'reconciledAt': reconciledAt,
  };
}
