import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_alert.dart';
import '../models/fermentation_batch.dart';
import '../models/firestore_enums.dart';

class AlertsRepository {
  AlertsRepository(this._firestore);

  final FirebaseFirestore _firestore;
  final Set<String> _checkedDueBatches = <String>{};

  CollectionReference<AppAlert> get alerts => _firestore
      .collection('alerts')
      .withConverter<AppAlert>(
        fromFirestore: AppAlert.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Stream<List<AppAlert>> watchAlerts(String userId, {int limit = 50}) => alerts
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  AppAlert buildAlert({
    String? id,
    required String userId,
    required AlertType type,
    required String title,
    required String message,
    String? targetType,
    String? targetId,
    Timestamp? createdAt,
  }) {
    final ref = id == null ? alerts.doc() : alerts.doc(id);
    return AppAlert(
      id: ref.id,
      userId: userId,
      type: type,
      title: title,
      message: message,
      targetType: targetType,
      targetId: targetId,
      isRead: false,
      createdAt: createdAt ?? Timestamp.now(),
    );
  }

  void addToBatch(
    WriteBatch batch, {
    String? id,
    required String userId,
    required AlertType type,
    required String title,
    required String message,
    String? targetType,
    String? targetId,
    Timestamp? createdAt,
  }) {
    final alert = buildAlert(
      id: id,
      userId: userId,
      type: type,
      title: title,
      message: message,
      targetType: targetType,
      targetId: targetId,
      createdAt: createdAt,
    );
    batch.set(alerts.doc(alert.id), alert);
  }

  Future<void> createAlert({
    String? id,
    required String userId,
    required AlertType type,
    required String title,
    required String message,
    String? targetType,
    String? targetId,
  }) async {
    final alert = buildAlert(
      id: id,
      userId: userId,
      type: type,
      title: title,
      message: message,
      targetType: targetType,
      targetId: targetId,
    );
    await alerts.doc(alert.id).set(alert);
  }

  Future<void> markAsRead(String alertId) async {
    await alerts.doc(alertId).update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    final unread = await alerts
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .limit(100)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> deleteAlert(String alertId) async {
    await alerts.doc(alertId).delete();
  }

  /// Generates a one-time alert per due fermentation batch owned by [userId].
  Future<void> syncDueFermentationAlerts({
    required String userId,
    required List<FermentationBatch> batches,
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();
    for (final batch in batches) {
      if (batch.status != FermentationStatus.fermenting) {
        continue;
      }
      if (batch.endsAt.toDate().isAfter(currentTime)) continue;
      final alertId = 'batch_due_${batch.id}_$userId';
      if (!_checkedDueBatches.add(alertId)) continue;
      try {
        final matches = await alerts.where('userId', isEqualTo: userId).get();
        if (matches.docs.any(
          (doc) =>
              doc.data().type == AlertType.fermentation &&
              doc.data().targetType == 'fermentationBatch' &&
              doc.data().targetId == batch.id,
        )) {
          continue;
        }
        final existing = await alerts.doc(alertId).get();
        if (existing.exists) continue;
        await createAlert(
          id: alertId,
          userId: userId,
          type: AlertType.fermentation,
          title: 'Fermentation batch ready',
          message:
              '${batch.displayCode}, Ready, ${(batch.wetWeightG / 1000).toStringAsFixed(1)} kg, started ${batch.startedAt.toDate().toLocal().toString().substring(0, 10)}.',
          targetType: 'fermentationBatch',
          targetId: batch.id,
        );
      } catch (_) {
        _checkedDueBatches.remove(alertId);
      }
    }
  }
}
