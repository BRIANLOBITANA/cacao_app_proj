import 'package:cloud_firestore/cloud_firestore.dart';

class RequisitionItem {
  const RequisitionItem({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.quantityRequested,
    required this.estimatedUnitPrice,
    this.pricingUnit,
    this.kind,
  });

  final String id;
  final String itemId;
  final String itemName;
  final int quantityRequested;
  final int estimatedUnitPrice;

  /// Missing on historical records, where a weight price was per gram.
  final String? pricingUnit;
  final String? kind;
  bool get isWetBeans => kind == 'wetBeans';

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
      pricingUnit: data['pricingUnit'] as String?,
      kind: data['kind'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'itemId': itemId,
    'itemName': itemName,
    'quantityRequested': quantityRequested,
    'estimatedUnitPrice': estimatedUnitPrice,
    if (pricingUnit != null) 'pricingUnit': pricingUnit,
    if (kind != null) 'kind': kind,
  };
}
