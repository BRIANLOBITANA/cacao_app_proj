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

  /// Document ID of the walk-in (unregistered) supplier.
  static const String walkInId = 'walkin';

  /// Creates `suppliers/walkin` when it does not exist yet. Never overwrites
  /// an existing document. If the read fails (for example offline with no
  /// cached copy) nothing is written and the call returns quietly.
  Future<void> ensureWalkIn() async {
    final ref = _firestore.collection('suppliers').doc(walkInId);
    try {
      final snapshot = await ref.get().timeout(const Duration(seconds: 4));
      if (snapshot.exists) return;
      await ref
          .set(const Supplier(id: walkInId, name: 'Non-regular supplier', isRegular: false).toFirestore())
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Best effort: the form still works with the suppliers that exist.
    }
  }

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
