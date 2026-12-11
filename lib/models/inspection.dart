import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';
import 'pickup_inspection.dart';
import 'wet_pickup_inspection.dart';

class Inspection {
  const Inspection({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    this.receiptPath,
    this.defectRateBps,
    this.pickup,
    this.wetPickup,
    this.acceptedThroughG,
    required this.inspectedBy,
    required this.totalWeightG,
    required this.defectiveWeightG,
    required this.grade,
    required this.inspectedAt,
  });

  final String id;
  final String supplierId;
  final String supplierName;
  final String? receiptPath;
  final int? defectRateBps;
  final PickupInspection? pickup;
  final WetPickupInspection? wetPickup;
  String? get pickupRequisitionId =>
      pickup?.requisitionId ?? wetPickup?.requisitionId;
  String? get pickupAssignmentId =>
      pickup?.assignmentId ?? wetPickup?.assignmentId;
  final int? acceptedThroughG;
  final String inspectedBy;
  final int totalWeightG;
  final int defectiveWeightG;
  final SupplierGrade grade;
  final Timestamp inspectedAt;

  factory Inspection.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Inspection(
      id: snapshot.id,
      supplierId: data['supplierId'] as String,
      supplierName: data['supplierName'] as String,
      receiptPath: data['receiptPath'] as String?,
      defectRateBps: data['defectRateBps'] as int?,
      acceptedThroughG: data['acceptedThroughG'] as int?,
      pickup: data['stage'] == 'pickup' && data['beanType'] == 'dry'
          ? PickupInspection.fromMap(data)
          : null,
      wetPickup: data['stage'] == 'pickup' && data['beanType'] == 'wet'
          ? WetPickupInspection.fromMap(data)
          : null,
      inspectedBy: data['inspectedBy'] as String,
      totalWeightG: data['totalWeightG'] as int,
      defectiveWeightG: data['defectiveWeightG'] as int,
      grade: SupplierGrade.values.byWireValue(data['grade'] as String),
      inspectedAt: data['inspectedAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'supplierId': supplierId,
    'supplierName': supplierName,
    'receiptPath': receiptPath,
    if (defectRateBps != null) 'defectRateBps': defectRateBps,
    if (acceptedThroughG != null) 'acceptedThroughG': acceptedThroughG,
    'inspectedBy': inspectedBy,
    'totalWeightG': totalWeightG,
    'defectiveWeightG': defectiveWeightG,
    'grade': grade.wireValue,
    'inspectedAt': inspectedAt,
    ...?pickup?.toFirestore(),
    ...?wetPickup?.toFirestore(),
  };
}
