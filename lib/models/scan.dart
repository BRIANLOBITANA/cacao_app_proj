import 'package:cloud_firestore/cloud_firestore.dart';

class Scan {
  const Scan({
    required this.id,
    required this.requisitionId,
    required this.reviewId,
    required this.page,
    required this.mimeType,
    required this.dataBase64,
    required this.createdAt,
  });

  final String id;
  final String requisitionId;
  final String reviewId;
  final int page;
  final String mimeType;
  final String dataBase64;
  final Timestamp createdAt;

  factory Scan.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Scan(
      id: snapshot.id,
      requisitionId: data['requisitionId'] as String,
      reviewId: data['reviewId'] as String,
      page: data['page'] as int,
      mimeType: data['mimeType'] as String,
      dataBase64: data['dataBase64'] as String,
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'requisitionId': requisitionId,
    'reviewId': reviewId,
    'page': page,
    'mimeType': mimeType,
    'dataBase64': dataBase64,
    'createdAt': createdAt,
  };
}
