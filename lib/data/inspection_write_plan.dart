import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/grading.dart';
import '../core/weights.dart';
import '../models/activity_log.dart';
import '../models/firestore_enums.dart';
import '../models/inspection.dart';
import '../models/supplier.dart';

class InspectionValidationException implements Exception {
  const InspectionValidationException(this.error);

  final InspectionWeightError error;

  @override
  String toString() => 'InspectionValidationException($error)';
}

/// Everything one inspection save writes, computed without touching Firestore.
///
/// The repository commits these three documents in a single `WriteBatch`:
/// the new inspection, the supplier's `currentGrade` field only, and one
/// activity log entry.
class InspectionWritePlan {
  const InspectionWritePlan({
    required this.inspection,
    required this.supplierGrade,
    required this.activityLog,
  });

  final Inspection inspection;
  final SupplierGrade supplierGrade;
  final ActivityLog activityLog;
}

InspectionWritePlan planInspection({
  required String inspectionId,
  required String activityLogId,
  required Supplier supplier,
  required String inspectedBy,
  required int totalWeightG,
  required int defectiveWeightG,
  required DateTime inspectedAt,
  required DateTime now,
  required List<InspectionSample> existingRecent,
  String? receiptPath,
  GradeCutoffs cutoffs = GradeCutoffs.standard,
}) {
  final error = validateInspectionWeights(
    totalWeightG: totalWeightG,
    defectiveWeightG: defectiveWeightG,
  );
  if (error != null) throw InspectionValidationException(error);

  final deliveryGrade = gradeForWeights(
    totalWeightG: totalWeightG,
    defectiveWeightG: defectiveWeightG,
    cutoffs: cutoffs,
  );

  // The new inspection may not be in the query result yet (offline), so it is
  // merged in memory before the supplier grade is computed.
  final newSample = InspectionSample(
    inspectedAt: inspectedAt,
    totalWeightG: totalWeightG,
    defectiveWeightG: defectiveWeightG,
  );
  final newSupplierGrade = supplierGrade([
    ...existingRecent,
    newSample,
  ], cutoffs: cutoffs)!;

  final inspection = Inspection(
    id: inspectionId,
    supplierId: supplier.id,
    supplierName: supplier.name,
    receiptPath: receiptPath,
    inspectedBy: inspectedBy,
    totalWeightG: totalWeightG,
    defectiveWeightG: defectiveWeightG,
    grade: deliveryGrade,
    inspectedAt: Timestamp.fromDate(inspectedAt),
  );

  final percent = formatDefectPercent(defectiveWeightG, totalWeightG);
  final activityLog = ActivityLog(
    id: activityLogId,
    userId: inspectedBy,
    action: 'create',
    entityType: 'Inspection',
    entityId: inspectionId,
    newValues: {
      'supplierId': supplier.id,
      'totalWeightG': totalWeightG,
      'defectiveWeightG': defectiveWeightG,
      'grade': deliveryGrade.wireValue,
    },
    description:
        'Inspected ${supplier.name}: $percent defective, '
        'grade ${deliveryGrade.wireValue}',
    createdAt: Timestamp.fromDate(now),
  );

  return InspectionWritePlan(
    inspection: inspection,
    supplierGrade: newSupplierGrade,
    activityLog: activityLog,
  );
}
