import 'package:cloud_firestore/cloud_firestore.dart';

/// One accepted delivery against a purchase receipt.
class PurchaseReceiving {
  const PurchaseReceiving({
    required this.id,
    required this.quantity,
    required this.recordedBy,
    required this.receivedAt,
    required this.note,
    this.fermentationBatchId,
  });

  final String id;
  final int quantity;
  final String recordedBy;
  final Timestamp receivedAt;
  final String note;
  final String? fermentationBatchId;

  factory PurchaseReceiving.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return PurchaseReceiving(
      id: snapshot.id,
      quantity: data['quantity'] as int,
      recordedBy: data['recordedBy'] as String,
      receivedAt: data['receivedAt'] as Timestamp,
      note: data['note'] as String,
      fermentationBatchId: data['fermentationBatchId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'quantity': quantity,
    'recordedBy': recordedBy,
    'receivedAt': receivedAt,
    'note': note,
    if (fermentationBatchId != null) 'fermentationBatchId': fermentationBatchId,
  };
}
