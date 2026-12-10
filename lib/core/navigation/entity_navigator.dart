import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/forecast/presentation/forecast_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../data/inventory_repository.dart';
import '../../features/requisitions/presentation/requisition_detail_screen.dart';
import '../../features/suppliers/presentation/suppliers_screen.dart';
import '../widgets/app_feedback.dart';

/// Navigates to the screen matching [entityType] and [entityId].
///
/// Checks document existence in Firestore when [firestore] is supplied so
/// tapping a log or alert for a deleted item shows a clear notice.
Future<void> openTargetEntity(
  BuildContext context, {
  required String? entityType,
  required String? entityId,
  FirebaseFirestore? firestore,
  VoidCallback? onOpenProfile,
}) async {
  if (entityType == null || entityType.isEmpty) {
    appMessage('No linked item for this entry.');
    return;
  }

  final normalized = entityType.toLowerCase();

  if (normalized == 'user' || normalized == 'profile') {
    if (onOpenProfile != null) {
      onOpenProfile();
    } else {
      appMessage('Viewing your profile.');
    }
    return;
  }

  if (normalized == 'requisition') {
    if (entityId == null || entityId.isEmpty) {
      appMessage('Requisition reference is missing.');
      return;
    }
    if (firestore != null) {
      final snap = await firestore
          .collection('requisitions')
          .doc(entityId)
          .get();
      if (!snap.exists) {
        appMessage('This requisition no longer exists.');
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => RequisitionDetailScreen(entityId)),
    );
    return;
  }

  if (normalized == 'inventoryitem' || normalized == 'inventory') {
    if (entityId == null || entityId.isEmpty) {
      if (!context.mounted) return;
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const InventoryScreen()));
      return;
    }
    if (firestore != null) {
      final item = await InventoryRepository(firestore)
          .getInventoryItem(entityId);
      if (item == null) {
        appMessage('This inventory item no longer exists.');
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ItemScreen(id: entityId)));
    return;
  }

  if (normalized == 'fermentationbatch' || normalized == 'batch') {
    if (firestore != null && entityId != null && entityId.isNotEmpty) {
      final batch = await InventoryRepository(firestore)
          .getFermentationBatch(entityId);
      if (batch == null) {
        appMessage('This fermentation batch no longer exists.');
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BatchScreen(selectedBatchId: entityId)),
    );
    return;
  }

  if (normalized == 'inspection' || normalized == 'supplier') {
    if (firestore != null &&
        normalized == 'supplier' &&
        entityId != null &&
        entityId.isNotEmpty) {
      final snap = await firestore.collection('suppliers').doc(entityId).get();
      if (!snap.exists) {
        appMessage('This supplier no longer exists.');
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SuppliersScreen()));
    return;
  }

  if (normalized == 'harvestrecord' || normalized == 'forecast') {
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ForecastScreen()));
    return;
  }

  appMessage('No screen linked for $entityType.');
}
