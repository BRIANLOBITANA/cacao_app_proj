import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/grading.dart';
import '../core/weights.dart';
import '../models/activity_log.dart';
import '../models/firestore_enums.dart';
import '../models/inspection.dart';
import '../models/pickup_inspection.dart';
import '../models/supplier.dart';
import '../models/wet_pickup_inspection.dart';

class InspectionValidationException implements Exception {
  const InspectionValidationException(this.error);

  final InspectionWeightError error;

  @override
  String toString() => 'InspectionValidationException($error)';
}

/// Everything one inspection save writes, computed without touching Firestore.
///
/// The repository commits these three documents in a single `WriteBatch`:
/// the new inspection, the supplier's current quality summary, and one
/// activity log entry.
class InspectionWritePlan {
  const InspectionWritePlan({
    required this.inspection,
    required this.supplierGrade,
    required this.supplierDefectRateBps,
    required this.defectSampleCount,
    required this.lastInspectionAt,
    required this.activityLog,
  });

  final Inspection inspection;
  final SupplierGrade supplierGrade;
  final int supplierDefectRateBps;
  final int defectSampleCount;
  final Timestamp lastInspectionAt;
  final ActivityLog activityLog;

  Map<String, dynamic> get supplierSummary => {
    'currentGrade': supplierGrade.wireValue,
    'defectRateBps': supplierDefectRateBps,
    'defectSampleCount': defectSampleCount,
    'lastInspectionAt': lastInspectionAt,
    'lastQualityWriteId': inspection.id,
  };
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
  PickupInspection? pickup,
  WetPickupInspection? wetPickup,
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
  final recent = latestSamples([...existingRecent, newSample]);
  final newSupplierGrade = supplierGrade(recent, cutoffs: cutoffs)!;
  final pooledRate = defectRateBps(
    recent.fold(0, (grams, sample) => grams + sample.defectiveWeightG),
    recent.fold(0, (grams, sample) => grams + sample.totalWeightG),
  );

  final inspection = Inspection(
    id: inspectionId,
    supplierId: supplier.id,
    supplierName: supplier.name,
    receiptPath: receiptPath,
    pickup: pickup,
    wetPickup: wetPickup,
    inspectedBy: inspectedBy,
    totalWeightG: totalWeightG,
    defectiveWeightG: defectiveWeightG,
    grade: deliveryGrade,
    defectRateBps: defectRateBps(defectiveWeightG, totalWeightG),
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
      if (pickup != null) ...{
        'requisitionId': pickup.requisitionId,
        'assignmentId': pickup.assignmentId,
        'quoteId': pickup.quoteId,
        'outcome': pickup.result.outcome.name,
      },
      if (wetPickup != null) ...{
        'requisitionId': wetPickup.requisitionId,
        'assignmentId': wetPickup.assignmentId,
        'defectRateBps': inspection.defectRateBps,
        ...wetPickup.weights.toFirestore(),
      },
    },
    description:
        '${wetPickup != null
            ? 'Recorded wet-bean pickup QA for'
            : pickup != null
            ? 'Recorded dried-bean pickup QA for'
            : 'Inspected'} ${supplier.name}: $percent defective, '
        'grade ${deliveryGrade.wireValue}',
    createdAt: Timestamp.fromDate(now),
  );

  return InspectionWritePlan(
    inspection: inspection,
    supplierGrade: newSupplierGrade,
    supplierDefectRateBps: pooledRate,
    defectSampleCount: recent.length,
    lastInspectionAt: Timestamp.fromDate(recent.first.inspectedAt),
    activityLog: activityLog,
  );
}
