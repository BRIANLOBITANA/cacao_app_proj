import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.isRegular,
    this.currentGrade,
    this.isApproved = false,
    this.approvedBy,
    this.approvedAt,
    this.approvalNote,
    this.defectRateBps,
    this.defectSampleCount,
    this.lastInspectionAt,
  });

  final String id;
  final String name;
  final String? phone;
  final String? address;
  final bool isRegular;
  final SupplierGrade? currentGrade;
  final bool isApproved;
  final String? approvedBy;
  final Timestamp? approvedAt;
  final String? approvalNote;
  final int? defectRateBps;
  final int? defectSampleCount;
  final Timestamp? lastInspectionAt;

  factory Supplier.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Supplier(
      id: snapshot.id,
      name: data['name'] == 'Walk-in'
          ? 'Non-regular supplier'
          : data['name'] as String,
      address: data['address'] as String?,
      phone: data['phone'] as String?,
      isRegular: data['isRegular'] as bool,
      isApproved: data['isApproved'] as bool? ?? false,
      approvedBy: data['approvedBy'] as String?,
      approvedAt: data['approvedAt'] as Timestamp?,
      approvalNote: data['approvalNote'] as String?,
      defectRateBps: data['defectRateBps'] as int?,
      defectSampleCount: data['defectSampleCount'] as int?,
      lastInspectionAt: data['lastInspectionAt'] as Timestamp?,
      currentGrade: data['currentGrade'] == null
          ? null
          : SupplierGrade.values.byWireValue(data['currentGrade'] as String),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'phone': phone,
    if (address != null) 'address': address,
    'isRegular': isRegular,
    'isApproved': isApproved,
    if (approvedBy != null) 'approvedBy': approvedBy,
    if (approvedAt != null) 'approvedAt': approvedAt,
    if (approvalNote != null) 'approvalNote': approvalNote,
    if (defectRateBps != null) 'defectRateBps': defectRateBps,
    if (defectSampleCount != null) 'defectSampleCount': defectSampleCount,
    if (lastInspectionAt != null) 'lastInspectionAt': lastInspectionAt,
    'currentGrade': currentGrade?.wireValue,
  };
}
