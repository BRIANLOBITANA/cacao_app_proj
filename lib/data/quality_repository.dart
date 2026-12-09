import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/inspection.dart';

class QualityRepository {
  const QualityRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Inspection> get inspections => _firestore
      .collection('inspections')
      .withConverter<Inspection>(
        fromFirestore: Inspection.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Inspection?> getInspection(String inspectionId) async {
    final snapshot = await inspections.doc(inspectionId).get();
    return snapshot.data();
  }

  Stream<List<Inspection>> watchInspections({int limit = 50}) => inspections
      .orderBy('inspectedAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
}
