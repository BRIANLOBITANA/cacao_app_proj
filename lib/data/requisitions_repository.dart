import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/assignment_receipt.dart';
import '../models/requisition.dart';
import '../models/requisition_assignment.dart';
import '../models/requisition_item.dart';
import '../models/requisition_review.dart';
import '../models/scan.dart';

import '../models/firestore_enums.dart';
import '../models/app_user.dart';
import '../models/activity_log.dart';
import 'users_repository.dart';

typedef RequisitionEntry = ({Requisition requisition, bool pending});

class SavedRequisition {
  const SavedRequisition(this.header, this.lines);
  final Requisition header;
  final List<RequisitionItem> lines;

  void checkComplete() {
    final ids = header.itemIds;
    if (ids == null) return; // Legacy headers are read using server-only pages.
    final found = lines.map((line) => line.id).toSet();
    if (found.length != ids.length || !found.containsAll(ids)) {
      throw StateError(
        'Some line items are unavailable. Reconnect to load the complete requisition.',
      );
    }
  }
}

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

  String newLineId() => requisitions.doc().id;

  Stream<List<RequisitionEntry>> watchList(RequisitionStatus? status) {
    Query<Requisition> query = requisitions;
    if (status != null) {
      query = query.where('status', isEqualTo: status.wireValue);
    }
    return query
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots(includeMetadataChanges: true)
        .map(
          (page) => [
            for (final doc in page.docs)
              (requisition: doc.data(), pending: doc.metadata.hasPendingWrites),
          ],
        );
  }

  Stream<RequisitionEntry?> watchEntry(String id) =>
      requisitions.doc(id).snapshots(includeMetadataChanges: true).map((doc) {
        final header = doc.data();
        return header == null
            ? null
            : (requisition: header, pending: doc.metadata.hasPendingWrites);
      });

  Future<SavedRequisition> loadComplete(Requisition header) async {
    final collected = <String, RequisitionItem>{};
    final ids = header.itemIds;
    if (ids == null) {
      QueryDocumentSnapshot<RequisitionItem>? cursor;
      do {
        var page = items(header.id).orderBy(FieldPath.documentId).limit(50);
        if (cursor != null) page = page.startAfterDocument(cursor);
        final snapshot = await page.get(
          const GetOptions(source: Source.server),
        );
        for (final doc in snapshot.docs) {
          collected[doc.id] = doc.data();
        }
        if (snapshot.docs.length < 50) break;
        cursor = snapshot.docs.last;
      } while (true);
    } else {
      for (var start = 0; start < ids.length; start += 30) {
        final group = ids.skip(start).take(30).toList();
        final snapshot = await items(header.id)
            .where(FieldPath.documentId, whereIn: group)
            .limit(30)
            .get();
        for (final doc in snapshot.docs) {
          collected[doc.id] = doc.data();
        }
      }
    }
    final saved = SavedRequisition(header, [
      for (final id in ids ?? collected.keys)
        if (collected.containsKey(id)) collected[id]!,
    ]);
    saved.checkComplete();
    return saved;
  }

  Future<bool> claimDeviceCode(String code, String uid) =>
      _firestore.runTransaction((tx) async {
        final ref = _firestore.collection('deviceCodes').doc(code);
        if ((await tx.get(ref)).exists) return false;
        tx.set(ref, {
          'registeredBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      });

  void _requireOfficer(AppUser actor) {
    if (actor.role != UserRole.procurementOfficer) {
      throw StateError('A procurement officer is required.');
    }
  }

  void _validateLines(List<RequisitionItem> lines) {
    if (lines.isEmpty) throw StateError('Add at least one item.');
    final itemIds = <String>{};
    final lineIds = <String>{};
    for (final line in lines) {
      if (line.id.isEmpty ||
          line.itemId.isEmpty ||
          line.itemName.trim().isEmpty ||
          line.quantityRequested <= 0 ||
          line.estimatedUnitPrice < 0 ||
          !itemIds.add(line.itemId) ||
          !lineIds.add(line.id)) {
        throw StateError('Check the item, quantity, and price on each line.');
      }
    }
  }

  void _log(
    WriteBatch batch,
    String id,
    String number,
    AppUser actor,
    String action,
    int revision,
  ) {
    final ref = UsersRepository(_firestore).activityLogs
        .doc('${id}_${action}_$revision');
    batch.set(
      ref,
      ActivityLog(
        id: ref.id,
        userId: actor.uid,
        action: action,
        entityType: 'requisition',
        entityId: id,
        description: '$number ${action == 'create' ? 'created' : 'submitted'}.',
        createdAt: Timestamp.now(),
      ),
    );
  }

  Future<void> createDraft({
    required String number,
    required AppUser actor,
    required RequisitionTriggerType trigger,
    required String notes,
    required List<RequisitionItem> lines,
  }) {
    _requireOfficer(actor);
    _validateLines(lines);
    final ref = requisitions.doc(number);
    final batch = _firestore.batch();
    batch.set(
      ref,
      Requisition(
        id: ref.id,
        requisitionNo: number,
        triggerType: trigger,
        preparedBy: actor.uid,
        preparedByName: actor.name,
        notes: notes,
        status: RequisitionStatus.draft,
        createdAt: Timestamp.now(),
        itemIds: lines.map((line) => line.id).toList(),
        revision: 1,
      ),
    );
    for (final line in lines) {
      batch.set(items(ref.id).doc(line.id), line);
    }
    _log(batch, ref.id, number, actor, 'create', 1);
    return batch.commit();
  }

  Future<void> editDraft(
    SavedRequisition original,
    AppUser actor,
    RequisitionTriggerType trigger,
    String notes,
    List<RequisitionItem> lines,
  ) {
    _requireOfficer(actor);
    original.checkComplete();
    _validateLines(lines);
    final header = original.header;
    if (header.status != RequisitionStatus.draft) {
      throw StateError('Only drafts can be edited.');
    }
    final old = {for (final line in original.lines) line.id: line};
    final batch = _firestore.batch();
    batch.update(requisitions.doc(header.id), {
      if (trigger != header.triggerType) 'triggerType': trigger.wireValue,
      if (notes != header.notes) 'notes': notes,
      'itemIds': lines.map((line) => line.id).toList(),
      'revision': header.revision + 1,
    });
    for (final line in lines) {
      final ref = items(header.id).doc(line.id);
      final previous = old.remove(line.id);
      if (previous == null) {
        batch.set(ref, line);
      } else {
        final before = previous.toFirestore();
        final changes = line.toFirestore()
          ..removeWhere((key, value) => before[key] == value);
        if (changes.isNotEmpty) batch.update(ref, changes);
      }
    }
    for (final removed in old.keys) {
      batch.delete(items(header.id).doc(removed));
    }
    return batch.commit();
  }

  Future<void> submit(SavedRequisition original, AppUser actor) {
    _requireOfficer(actor);
    original.checkComplete();
    _validateLines(original.lines);
    final header = original.header;
    if (header.status != RequisitionStatus.draft) {
      throw StateError('Only drafts can be submitted.');
    }
    final batch = _firestore.batch();
    batch.update(requisitions.doc(header.id), {
      'status': 'submitted',
      'revision': header.revision + 1,
      if (header.itemIds == null)
        'itemIds': original.lines.map((line) => line.id).toList(),
    });
    _log(
      batch,
      header.id,
      header.requisitionNo,
      actor,
      'submit',
      header.revision + 1,
    );
    return batch.commit();
  }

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
