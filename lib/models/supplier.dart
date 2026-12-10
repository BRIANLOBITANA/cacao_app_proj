import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.isRegular,
    this.currentGrade,
  });

  final String id;
  final String name;
  final String? phone;
  final String? address;
  final bool isRegular;
  final SupplierGrade? currentGrade;

  factory Supplier.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Supplier(
      id: snapshot.id,
      name: data['name'] == 'Walk-in' ? 'Non-regular supplier' : data['name'] as String,
      address: data['address'] as String?,
      phone: data['phone'] as String?,
      isRegular: data['isRegular'] as bool,
      currentGrade: data['currentGrade'] == null
          ? null
          : SupplierGrade.values.byWireValue(data['currentGrade'] as String),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'phone': phone,
    if (address != null) 'address': address,
    'isRegular': isRegular,
    'currentGrade': currentGrade?.wireValue,
  };
}
