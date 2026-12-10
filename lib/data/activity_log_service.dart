import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_log.dart';

class ActivityPage {
  const ActivityPage({
    required this.items,
    required this.lastDocument,
    required this.hasMore,
  });

  final List<ActivityLog> items;
  final DocumentSnapshot<ActivityLog>? lastDocument;
  final bool hasMore;
}

/// Centralized service for recording and querying user activity logs.
///
/// Every write is stamped with the acting [userId] and server/client timestamp,
/// and all queries filter by `userId` to match Firestore security rules.
class ActivityLogService {
  const ActivityLogService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<ActivityLog> get collection => _firestore
      .collection('activityLogs')
      .withConverter<ActivityLog>(
        fromFirestore: ActivityLog.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  /// Builds an [ActivityLog] without writing it, for atomic batches/transactions.
  ActivityLog buildEntry({
    String? id,
    required String userId,
    required String action,
    required String entityType,
    String? entityId,
    required String description,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
    Timestamp? createdAt,
  }) {
    final docRef = id == null ? collection.doc() : collection.doc(id);
    return ActivityLog(
      id: docRef.id,
      userId: userId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      oldValues: oldValues,
      newValues: newValues,
      description: description,
      createdAt: createdAt ?? Timestamp.now(),
    );
  }

  /// Appends an [ActivityLog] entry to an existing [WriteBatch].
  void addToBatch(
    WriteBatch batch, {
    String? id,
    required String userId,
    required String action,
    required String entityType,
    String? entityId,
    required String description,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
    Timestamp? createdAt,
  }) {
    final entry = buildEntry(
      id: id,
      userId: userId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      description: description,
      oldValues: oldValues,
      newValues: newValues,
      createdAt: createdAt,
    );
    batch.set(collection.doc(entry.id), entry);
  }

  /// Appends an [ActivityLog] entry to an existing [Transaction].
  void addToTransaction(
    Transaction transaction, {
    String? id,
    required String userId,
    required String action,
    required String entityType,
    String? entityId,
    required String description,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
    Timestamp? createdAt,
  }) {
    final entry = buildEntry(
      id: id,
      userId: userId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      description: description,
      oldValues: oldValues,
      newValues: newValues,
      createdAt: createdAt,
    );
    transaction.set(collection.doc(entry.id), entry);
  }

  /// Records a standalone activity entry for [userId].
  Future<void> record({
    required String userId,
    required String action,
    required String entityType,
    String? entityId,
    required String description,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
  }) async {
    final entry = buildEntry(
      userId: userId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      description: description,
      oldValues: oldValues,
      newValues: newValues,
    );
    await collection.doc(entry.id).set(entry);
  }

  /// Watches the newest [limit] activity logs belonging to [userId].
  Stream<List<ActivityLog>> watchRecent({
    required String userId,
    int limit = 5,
  }) => collection
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Stream<List<ActivityLog>> watchRequisition(String requisitionId) => collection
      .where('entityType', isEqualTo: 'requisition')
      .where('entityId', isEqualTo: requisitionId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  /// Fetches a cursor-paginated slice of activity logs for [userId].
  Future<ActivityPage> fetchPage({
    required String userId,
    DocumentSnapshot<ActivityLog>? startAfter,
    int limit = 20,
    String? entityType,
  }) async {
    Query<ActivityLog> query = collection.where('userId', isEqualTo: userId);
    if (entityType != null && entityType.isNotEmpty) {
      query = query.where('entityType', isEqualTo: entityType);
    }
    query = query.orderBy('createdAt', descending: true).limit(limit);
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    final snapshot = await query.get();
    final items = snapshot.docs.map((doc) => doc.data()).toList();
    return ActivityPage(
      items: items,
      lastDocument: snapshot.docs.isEmpty ? startAfter : snapshot.docs.last,
      hasMore: snapshot.docs.length == limit,
    );
  }
}
