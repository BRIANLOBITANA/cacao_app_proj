import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class AppAlert {
  const AppAlert({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    this.targetType,
    this.targetId,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final AlertType type;
  final String title;
  final String message;
  final String? targetType;
  final String? targetId;
  final bool isRead;
  final Timestamp createdAt;

  AppAlert copyWith({bool? isRead}) => AppAlert(
    id: id,
    userId: userId,
    type: type,
    title: title,
    message: message,
    targetType: targetType,
    targetId: targetId,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
  );

  factory AppAlert.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return AppAlert(
      id: snapshot.id,
      userId: data['userId'] as String,
      type: AlertType.values.byWireValue(data['type'] as String),
      title: data['title'] as String,
      message: data['message'] as String,
      targetType: data['targetType'] as String?,
      targetId: data['targetId'] as String?,
      isRead: data['isRead'] as bool? ?? false,
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'type': type.wireValue,
    'title': title,
    'message': message,
    'targetType': targetType,
    'targetId': targetId,
    'isRead': isRead,
    'createdAt': createdAt,
  };
}
