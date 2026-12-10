import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/staff_session.dart';
import '../../data/inventory_repository.dart';
import '../../data/requisitions_repository.dart';
import '../../data/suppliers_repository.dart';
import '../../models/firestore_enums.dart';
import '../../models/requisition_assignment.dart';
import '../../models/assignment_receipt.dart';
import '../../models/requisition_review.dart';
import '../../models/scan.dart';
import 'scan_capture_service.dart';
import 'requisition_number.dart';

typedef AssignmentEntry = ({RequisitionAssignment assignment, bool pending});

final captureProvider = Provider((ref) => ScanCaptureService());
final reviewsPageProvider = StreamProvider.autoDispose
    .family<List<RequisitionReview>, ({String id, RequisitionReview? after})>(
      (ref, cursor) => ref
          .watch(requisitionsProvider)
          .watchReviews(cursor.id, after: cursor.after),
    );
final scanProvider = FutureProvider.autoDispose.family<Scan?, String>(
  (ref, id) => ref.watch(requisitionsProvider).getScan(id),
);

final requisitionsProvider = Provider(
  (ref) => RequisitionsRepository(ref.watch(firestoreProvider)),
);
final inventoryProvider = Provider(
  (ref) => InventoryRepository(ref.watch(firestoreProvider)),
);
final suppliersProvider = Provider(
  (ref) => SuppliersRepository(ref.watch(firestoreProvider)),
);
final partnersProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(suppliersProvider).loadPartners(),
);
final assignmentsProvider = FutureProvider.autoDispose
    .family<List<RequisitionAssignment>, String>((ref, id) async {
      final header = (await ref.watch(entryProvider(id).future))?.requisition;
      return header == null
          ? []
          : ref.watch(requisitionsProvider).loadAssignments(header);
    });
final assignmentProvider = StreamProvider.autoDispose
    .family<AssignmentEntry?, ({String id, String assignmentId})>(
      (ref, key) => ref
          .watch(requisitionsProvider)
          .assignments(key.id)
          .doc(key.assignmentId)
          .snapshots(includeMetadataChanges: true)
          .map((doc) {
            final assignment = doc.data();
            return assignment == null
                ? null
                : (
                    assignment: assignment,
                    pending: doc.metadata.hasPendingWrites,
                  );
          }),
    );
final receiptsProvider = FutureProvider.autoDispose
    .family<List<AssignmentReceipt>, ({String id, String assignmentId})>((
      ref,
      key,
    ) async {
      final assignment = (await ref.watch(assignmentProvider(key).future))
          ?.assignment;
      return assignment == null
          ? []
          : ref.watch(requisitionsProvider).loadReceipts(key.id, assignment);
    });
final catalogProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(inventoryProvider).loadCatalog(),
);

bool isRequisitionListPreconditionError(Object error) =>
    error is FirebaseException &&
    error.plugin == 'cloud_firestore' &&
    error.code == 'failed-precondition';

final listProvider = StreamProvider.autoDispose
    .family<List<RequisitionEntry>, RequisitionStatus?>(
      (ref, status) => ref.watch(requisitionsProvider).watchList(status),
      retry: (count, error) => isRequisitionListPreconditionError(error)
          ? null
          : ProviderContainer.defaultRetry(count, error),
    );
final entryProvider = StreamProvider.autoDispose
    .family<RequisitionEntry?, String>(
      (ref, id) => ref.watch(requisitionsProvider).watchEntry(id),
    );
final detailProvider = FutureProvider.autoDispose
    .family<SavedRequisition?, String>((ref, id) async {
      final repo = ref.watch(requisitionsProvider);
      final entry = ref.watch(entryProvider(id)).requireValue;
      return entry == null ? null : repo.loadComplete(entry.requisition);
    });

final numbersProvider = Provider((ref) {
  final repo = ref.watch(requisitionsProvider);
  final actor = ref.watch(staffProvider).requireValue!;
  final numbers = RequisitionNumbers(
    (code) => repo.claimDeviceCode(code, actor.uid),
  );
  ref.onDispose(numbers.close);
  return numbers;
});
final deviceReadyProvider = FutureProvider(
  (ref) => ref.watch(numbersProvider).prepare(),
);
