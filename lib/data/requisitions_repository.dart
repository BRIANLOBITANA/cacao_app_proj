import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/assignment_receipt.dart';
import '../models/requisition.dart';
import '../models/requisition_assignment.dart';
import '../models/requisition_item.dart';
import '../models/requisition_review.dart';
import '../models/scan.dart';

class RequisitionsRepository {
  const RequisitionsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Requisition> get requisitions => _firestore
      .collection('requisitions')
      .withConverter<Requisition>(
        fromFirestore: Requisition.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Requisition?> getRequisition(String requisitionId) async {
    final snapshot = await requisitions.doc(requisitionId).get();
    return snapshot.data();
  }

  Stream<Requisition?> watchRequisition(String requisitionId) => requisitions
      .doc(requisitionId)
      .snapshots()
      .map((snapshot) => snapshot.data());

  Stream<List<Requisition>> watchRequisitions({int limit = 50}) => requisitions
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<RequisitionItem> items(String requisitionId) =>
      requisitions
          .doc(requisitionId)
          .collection('items')
          .withConverter<RequisitionItem>(
            fromFirestore: RequisitionItem.fromFirestore,
            toFirestore: (value, _) => value.toFirestore(),
          );

  Future<RequisitionItem?> getItem(String requisitionId, String itemId) async {
    final snapshot = await items(requisitionId).doc(itemId).get();
    return snapshot.data();
  }

  Stream<List<RequisitionItem>> watchItems(
    String requisitionId, {
    int limit = 50,
  }) =>
      items(requisitionId)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<RequisitionReview> reviews(String requisitionId) =>
      requisitions
          .doc(requisitionId)
          .collection('reviews')
          .withConverter<RequisitionReview>(
            fromFirestore: RequisitionReview.fromFirestore,
            toFirestore: (value, _) => value.toFirestore(),
          );

  Future<RequisitionReview?> getReview(
    String requisitionId,
    String reviewId,
  ) async {
    final snapshot = await reviews(requisitionId).doc(reviewId).get();
    return snapshot.data();
  }

  Stream<List<RequisitionReview>> watchReviews(
    String requisitionId, {
    int limit = 50,
  }) =>
      reviews(requisitionId)
          .orderBy('decidedAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<RequisitionAssignment> assignments(
    String requisitionId,
  ) => requisitions
      .doc(requisitionId)
      .collection('assignments')
      .withConverter<RequisitionAssignment>(
        fromFirestore: RequisitionAssignment.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<RequisitionAssignment?> getAssignment(
    String requisitionId,
    String assignmentId,
  ) async {
    final snapshot = await assignments(requisitionId).doc(assignmentId).get();
    return snapshot.data();
  }

  Stream<List<RequisitionAssignment>> watchAssignments(
    String requisitionId, {
    int limit = 50,
  }) =>
      assignments(requisitionId)
          .orderBy('assignedAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<AssignmentReceipt> receipts(
    String requisitionId,
    String assignmentId,
  ) =>
      assignments(requisitionId)
          .doc(assignmentId)
          .collection('receipts')
          .withConverter<AssignmentReceipt>(
            fromFirestore: AssignmentReceipt.fromFirestore,
            toFirestore: (value, _) => value.toFirestore(),
          );

  Future<AssignmentReceipt?> getReceipt(
    String requisitionId,
    String assignmentId,
    String receiptId,
  ) async {
    final snapshot = await receipts(
      requisitionId,
      assignmentId,
    ).doc(receiptId).get();
    return snapshot.data();
  }

  Stream<List<AssignmentReceipt>> watchReceipts(
    String requisitionId,
    String assignmentId, {
    int limit = 50,
  }) => receipts(requisitionId, assignmentId)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<Scan> get scans => _firestore
      .collection('scans')
      .withConverter<Scan>(
        fromFirestore: Scan.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Scan?> getScan(String scanId) async {
    final snapshot = await scans.doc(scanId).get();
    return snapshot.data();
  }

  Stream<Scan?> watchScan(String scanId) =>
      scans.doc(scanId).snapshots().map((snapshot) => snapshot.data());
}
