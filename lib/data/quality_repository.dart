import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/grading.dart';
import '../core/weights.dart';
import '../models/activity_log.dart';
import '../models/firestore_enums.dart';
import '../models/inspection.dart';
import '../models/supplier.dart';
import 'activity_log_service.dart';
import 'alerts_repository.dart';
import 'inspection_write_plan.dart';

/// An inspection together with its local sync state.
class InspectionEntry {
  const InspectionEntry(this.inspection, {required this.pendingSync});

  final Inspection inspection;

  /// True while the document only exists on this device (not yet confirmed
  /// by the server).
  final bool pendingSync;
}

/// Outcome of [QualityRepository.saveInspection].
class SaveInspectionResult {
  const SaveInspectionResult({
    required this.inspectionId,
    required this.deliveryGrade,
    required this.supplierGrade,
    required this.pendingSync,
  });

  final String inspectionId;
  final SupplierGrade deliveryGrade;
  final SupplierGrade supplierGrade;

  /// True when the server did not confirm in time (usually offline). The
  /// batch is queued locally and syncs later.
  final bool pendingSync;
}

class QualityRepository {
  const QualityRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// How long to wait for the server before falling back to the local cache
  /// or treating a write as queued.
  static const Duration serverWait = Duration(seconds: 4);

  CollectionReference<Inspection> get inspections => _firestore
      .collection('inspections')
      .withConverter<Inspection>(
        fromFirestore: Inspection.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  CollectionReference<ActivityLog> get _activityLogs =>
      ActivityLogService(_firestore).collection;

  Future<Inspection?> getInspection(String inspectionId) async {
    final snapshot = await inspections.doc(inspectionId).get();
    return snapshot.data();
  }

  Stream<List<Inspection>> watchInspections({int limit = 50}) => inspections
      .orderBy('inspectedAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  /// Newest inspections with their pending-sync flag.
  Stream<List<InspectionEntry>> watchRecentInspectionEntries({
    int limit = 10,
    String? supplierId,
  }) =>
      (supplierId == null
              ? inspections
              : inspections.where('supplierId', isEqualTo: supplierId))
          .orderBy('inspectedAt', descending: true)
          .limit(limit)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => InspectionEntry(
                    doc.data(),
                    pendingSync: doc.metadata.hasPendingWrites,
                  ),
                )
                .toList(),
          );

  /// Grade cutoffs from the `settings` documents. A missing, unreadable or
  /// non-numeric setting falls back to its default (0.05, 0.10, 0.15).
  Future<GradeCutoffs> loadGradeCutoffs({Transaction? transaction}) async {
    double? numericValue(Map<String, dynamic>? data) {
      final value = data?['value'];
      return value is num ? value.toDouble() : null;
    }

    Future<double?> read(SettingKey key) async {
      final ref = _firestore.collection('settings').doc(key.wireValue);
      if (transaction != null) {
        return numericValue((await transaction.get(ref)).data());
      }
      try {
        return numericValue((await ref.get().timeout(serverWait)).data());
      } catch (_) {
        return null;
      }
    }

    final values = await Future.wait([
      read(SettingKey.gradeAMaxDefect),
      read(SettingKey.gradeBMaxDefect),
      read(SettingKey.gradeCMaxDefect),
    ]);
    const defaults = GradeCutoffs.standard;
    return GradeCutoffs(
      aMax: values[0] ?? defaults.aMax,
      bMax: values[1] ?? defaults.bMax,
      cMax: values[2] ?? defaults.cMax,
    );
  }

  /// The supplier's latest inspections as grading samples. Uses the server
  /// when reachable and the local cache otherwise.
  Future<List<InspectionSample>> recentSamples(
    String supplierId, {
    int limit = recentInspectionCount,
    bool serverOnly = false,
  }) async {
    final query = inspections
        .where('supplierId', isEqualTo: supplierId)
        .orderBy('inspectedAt', descending: true)
        .limit(limit);
    QuerySnapshot<Inspection> snapshot;
    if (serverOnly) {
      snapshot = await query.get(const GetOptions(source: Source.server));
    } else {
      try {
        snapshot = await query.get().timeout(serverWait);
      } on TimeoutException {
        snapshot = await query.get(const GetOptions(source: Source.cache));
      } on FirebaseException catch (error) {
        if (error.code != 'unavailable') rethrow;
        snapshot = await query.get(const GetOptions(source: Source.cache));
      }
    }
    return [
      for (final doc in snapshot.docs)
        if (!serverOnly || !doc.metadata.hasPendingWrites)
          InspectionSample(
            inspectedAt: doc.data().inspectedAt.toDate(),
            totalWeightG: doc.data().totalWeightG,
            defectiveWeightG: doc.data().defectiveWeightG,
          ),
    ];
  }

  /// Records an inspection in ONE batch: the inspection, the supplier's
  /// quality summary and an activity log.
  ///
  /// Works offline: the batch is queued by the Firestore SDK. When the server
  /// does not answer within [serverWait] the result has `pendingSync: true`
  /// instead of waiting forever.
  Future<SaveInspectionResult> saveInspection({
    required Supplier supplier,
    required String inspectedBy,
    required int totalWeightG,
    required int defectiveWeightG,
    required DateTime inspectedAt,
    String? receiptPath,
    GradeCutoffs? cutoffs,
  }) async {
    final effectiveCutoffs = cutoffs ?? await loadGradeCutoffs();
    final recent = await recentSamples(supplier.id);

    final inspectionRef = inspections.doc();
    final logRef = _activityLogs.doc();
    final plan = planInspection(
      inspectionId: inspectionRef.id,
      activityLogId: logRef.id,
      supplier: supplier,
      inspectedBy: inspectedBy,
      totalWeightG: totalWeightG,
      defectiveWeightG: defectiveWeightG,
      inspectedAt: inspectedAt,
      now: DateTime.now(),
      existingRecent: recent,
      receiptPath: receiptPath,
      cutoffs: effectiveCutoffs,
    );

    final batch = _firestore.batch()
      ..set(inspectionRef, plan.inspection)
      ..update(
        _firestore.collection('suppliers').doc(supplier.id),
        plan.supplierSummary,
      )
      ..set(logRef, plan.activityLog);

    if (plan.inspection.grade == SupplierGrade.c ||
        plan.inspection.grade == SupplierGrade.d) {
      AlertsRepository(_firestore).addToBatch(
        batch,
        userId: inspectedBy,
        type: AlertType.quality,
        title: 'Low quality delivery: ${supplier.name}',
        message:
            'Delivery scored Grade ${plan.inspection.grade.wireValue} (${formatDefectPercent(defectiveWeightG, totalWeightG)} defective).',
        targetType: 'supplier',
        targetId: supplier.id,
        createdAt: plan.activityLog.createdAt,
      );
    }

    final commit = batch.commit();
    var pendingSync = false;
    try {
      await commit.timeout(serverWait);
    } on TimeoutException {
      // Offline: the SDK keeps the batch queued and syncs it later.
      pendingSync = true;
      unawaited(commit.catchError((Object _) {}));
    }

    return SaveInspectionResult(
      inspectionId: plan.inspection.id,
      deliveryGrade: plan.inspection.grade,
      supplierGrade: plan.supplierGrade,
      pendingSync: pendingSync,
    );
  }
}
