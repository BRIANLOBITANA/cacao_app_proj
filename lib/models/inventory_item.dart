import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.variant,
    this.sizeG,
    this.productVariant,
    required this.unit,
    required this.quantityOnHand,
    required this.reorderLevel,
    this.lastMovementId,
    this.isDemo = false,
  });

  final String id;
  final String name;
  final InventoryCategory category;
  final InventoryVariant variant;
  final int? sizeG;
  final InventoryVariant? productVariant;
  final InventoryUnit unit;
  final int quantityOnHand;
  final int reorderLevel;
  final String? lastMovementId;
  final bool isDemo;

  bool get isDriedBeans =>
      category == InventoryCategory.bean &&
      variant == InventoryVariant.dried &&
      unit == InventoryUnit.g;

  factory InventoryItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return InventoryItem(
      id: snapshot.id,
      name: data['name'] as String,
      category: InventoryCategory.values.byWireValue(
        data['category'] as String,
      ),
      variant: InventoryVariant.values.byWireValue(data['variant'] as String),
      sizeG: data['sizeG'] as int?,
      productVariant: data['productVariant'] == null
          ? null
          : InventoryVariant.values.byWireValue(
              data['productVariant'] as String,
            ),
      unit: InventoryUnit.values.byWireValue(data['unit'] as String),
      quantityOnHand: data['quantityOnHand'] as int,
      reorderLevel: data['reorderLevel'] as int,
      lastMovementId: data['lastMovementId'] as String?,
      isDemo: data['isDemo'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'category': category.wireValue,
    'variant': variant.wireValue,
    'sizeG': sizeG,
    if (productVariant != null) 'productVariant': productVariant!.wireValue,
    'unit': unit.wireValue,
    'quantityOnHand': quantityOnHand,
    'reorderLevel': reorderLevel,
    if (lastMovementId != null) 'lastMovementId': lastMovementId,
    if (isDemo) 'isDemo': true,
  };
}
