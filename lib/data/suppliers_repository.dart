import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/consolidator.dart';
import '../models/supplier.dart';

class SuppliersRepository {
  const SuppliersRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Supplier> get suppliers => _firestore
      .collection('suppliers')
      .withConverter<Supplier>(
        fromFirestore: Supplier.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Supplier?> getSupplier(String supplierId) async {
    final snapshot = await suppliers.doc(supplierId).get();
    return snapshot.data();
  }

  Stream<List<Supplier>> watchSuppliers({int limit = 50}) => suppliers
      .orderBy('name')
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<Consolidator> get consolidators => _firestore
      .collection('consolidators')
      .withConverter<Consolidator>(
        fromFirestore: Consolidator.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Consolidator?> getConsolidator(String consolidatorId) async {
    final snapshot = await consolidators.doc(consolidatorId).get();
    return snapshot.data();
  }

  Stream<List<Consolidator>> watchConsolidators({int limit = 50}) =>
      consolidators
          .orderBy('name')
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
}
