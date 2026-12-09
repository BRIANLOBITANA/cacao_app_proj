import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/staff_session.dart';
import '../../data/inventory_repository.dart';
import '../../data/requisitions_repository.dart';
import '../../models/firestore_enums.dart';
import 'requisition_number.dart';

final requisitionsProvider = Provider(
  (ref) => RequisitionsRepository(ref.watch(firestoreProvider)),
);
final inventoryProvider = Provider(
  (ref) => InventoryRepository(ref.watch(firestoreProvider)),
);
final catalogProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(inventoryProvider).loadCatalog(),
);

final listProvider = StreamProvider.autoDispose
    .family<List<RequisitionEntry>, RequisitionStatus?>(
      (ref, status) => ref.watch(requisitionsProvider).watchList(status),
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
