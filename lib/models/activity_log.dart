import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityLog {
  const ActivityLog({
    required this.id,
    this.userId,
    required this.action,
    required this.entityType,
    this.entityId,
    this.oldValues,
    this.newValues,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String? userId;
  final String action;
  final String entityType;
  final String? entityId;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String description;
  final Timestamp createdAt;

  factory ActivityLog.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return ActivityLog(
      id: snapshot.id,
      userId: data['userId'] as String?,
      action: data['action'] as String,
      entityType: data['entityType'] as String,
      entityId: data['entityId'] as String?,
      oldValues: data['oldValues'] as Map<String, dynamic>?,
      newValues: data['newValues'] as Map<String, dynamic>?,
      description: data['description'] as String,
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'action': action,
    'entityType': entityType,
    'entityId': entityId,
    'oldValues': oldValues,
    'newValues': newValues,
    'description': description,
    'createdAt': createdAt,
  };
}
