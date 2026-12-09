import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class Inspection {
  const Inspection({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    this.receiptPath,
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
    'inspectedBy': inspectedBy,
    'totalWeightG': totalWeightG,
    'defectiveWeightG': defectiveWeightG,
    'grade': grade.wireValue,
    'inspectedAt': inspectedAt,
  };
}
