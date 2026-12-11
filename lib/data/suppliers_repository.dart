import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/consolidator.dart';
import '../models/cashier.dart';
import '../models/supplier.dart';

class SuppliersRepository {
  const SuppliersRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Future<
    ({List<Supplier> suppliers, List<Consolidator> consolidators, bool cached})
  >
  loadPartners() async {
    final supplierList = <Supplier>[];
    final consolidatorList = <Consolidator>[];
    var cached = false;
    QueryDocumentSnapshot<Supplier>? supplierCursor;
    while (true) {
      var query = suppliers
          .orderBy('name')
          .orderBy(FieldPath.documentId)
          .limit(50);
      if (supplierCursor != null) {
        query = query.startAfterDocument(supplierCursor);
      }
      final page = await query.get();
      cached |= page.metadata.isFromCache;
      supplierList.addAll(page.docs.map((doc) => doc.data()));
      if (page.docs.length < 50) break;
      supplierCursor = page.docs.last;
    }
    if (!supplierList.any((supplier) => supplier.id == 'walkin')) {
      supplierList.add(
        const Supplier(id: 'walkin', name: 'Walk-in market', isRegular: false),
      );
    }
    QueryDocumentSnapshot<Consolidator>? consolidatorCursor;
    while (true) {
      var query = consolidators
          .orderBy('name')
          .orderBy(FieldPath.documentId)
          .limit(50);
      if (consolidatorCursor != null) {
        query = query.startAfterDocument(consolidatorCursor);
      }
      final page = await query.get();
      cached |= page.metadata.isFromCache;
      consolidatorList.addAll(page.docs.map((doc) => doc.data()));
      if (page.docs.length < 50) break;
      consolidatorCursor = page.docs.last;
    }
    return (
      suppliers: supplierList,
      consolidators: consolidatorList,
      cached: cached,
    );
  }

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

  Future<void> setSellerApproval({
    required Supplier supplier,
    required bool approved,
    required String note,
    required String actorId,
  }) {
    final reason = note.trim();
    if (supplier.id == walkInId || reason.isEmpty || reason.length > 500) {
      throw ArgumentError('Select a supplier and give a reason of up to 500 characters.');
    }
    return suppliers.doc(supplier.id).update({
      'isApproved': approved,
      'approvedBy': actorId,
      'approvedAt': FieldValue.serverTimestamp(),
      'approvalNote': reason,
    });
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
          .set(
            const Supplier(
              id: walkInId,
              name: 'Non-regular supplier',
              isRegular: false,
            ).toFirestore(),
          )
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

  CollectionReference<Cashier> get cashiers => _firestore
      .collection('cashiers')
      .withConverter<Cashier>(
        fromFirestore: Cashier.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Stream<List<Cashier>> watchCashiers() => cashiers
      .orderBy('name')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
}
