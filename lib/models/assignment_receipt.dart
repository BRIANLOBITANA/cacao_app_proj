import 'package:cloud_firestore/cloud_firestore.dart';

class AssignmentReceipt {
  const AssignmentReceipt({
    required this.id,
    required this.receiptNo,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
  });

  final String id;
  final String receiptNo;
  final String itemId;
  final String itemName;
  final int quantity;
  final int unitPrice;

  factory AssignmentReceipt.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return AssignmentReceipt(
      id: snapshot.id,
      receiptNo: data['receiptNo'] as String,
      itemId: data['itemId'] as String,
      itemName: data['itemName'] as String,
      quantity: data['quantity'] as int,
      unitPrice: data['unitPrice'] as int,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'receiptNo': receiptNo,
    'itemId': itemId,
    'itemName': itemName,
    'quantity': quantity,
    'unitPrice': unitPrice,
  };
}
