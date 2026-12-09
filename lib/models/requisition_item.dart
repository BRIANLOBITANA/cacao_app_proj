import 'package:cloud_firestore/cloud_firestore.dart';

class RequisitionItem {
  const RequisitionItem({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.quantityRequested,
    required this.estimatedUnitPrice,
  });

  final String id;
  final String itemId;
  final String itemName;
  final int quantityRequested;
  final int estimatedUnitPrice;

  factory RequisitionItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return RequisitionItem(
      id: snapshot.id,
      itemId: data['itemId'] as String,
      itemName: data['itemName'] as String,
      quantityRequested: data['quantityRequested'] as int,
      estimatedUnitPrice: data['estimatedUnitPrice'] as int,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'itemId': itemId,
    'itemName': itemName,
    'quantityRequested': quantityRequested,
    'estimatedUnitPrice': estimatedUnitPrice,
  };
}
