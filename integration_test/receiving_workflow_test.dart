import 'dart:typed_data';

import 'package:cacao_app_prototype/data/inventory_repository.dart';
import 'package:cacao_app_prototype/data/quality_repository.dart';
import 'package:cacao_app_prototype/data/requisitions_repository.dart';
import 'package:cacao_app_prototype/data/users_repository.dart';
import 'package:cacao_app_prototype/models/assignment_receipt.dart';
import 'package:cacao_app_prototype/models/purchase_evidence.dart';
import 'package:cacao_app_prototype/models/supplier_notice.dart';
import 'package:cacao_app_prototype/models/wet_pickup_inspection.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'requisition_workflow_test.dart'
    show authPort, firestorePort, host, integer, project, seed, str;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'records wet pickup QA, then receives wet and dry beans and completes fermentation',
    (tester) async {
      final app = await Firebase.initializeApp(
        name: 'receiving-test',
        options: const FirebaseOptions(
          apiKey: 'demo-api-key',
          appId: '1:123456789:android:abc123',
          messagingSenderId: '123456789',
          projectId: project,
        ),
      );
      final auth = FirebaseAuth.instanceFor(app: app);
      await auth.useAuthEmulator(host, authPort, automaticHostMapping: false);
      final db = FirebaseFirestore.instanceFor(app: app);
      db.useFirestoreEmulator(host, firestorePort, automaticHostMapping: false);
      final suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final email = 'receiving-$suffix@example.test';
      final user = (await auth.createUserWithEmailAndPassword(
        email: email,
        password: 'local-receiving-test',
      )).user!;
      final timestamp = {
        'timestampValue': DateTime.now().toUtc().toIso8601String(),
      };
      final headerId = 'receiving-$suffix';
      final assignmentId = 'buy-$suffix';
      final supplierId = 'seller-$suffix';
      final dryItem = 'dry-$suffix';
      final fermentedItem = 'fermented-$suffix';
      final headerPath = 'requisitions/$headerId';
      final assignmentPath = '$headerPath/assignments/$assignmentId';
      await seed({
        'users/${user.uid}': {
          'name': str('Receiving clerk'),
          'role': str('procurement_officer'),
          'email': str(email),
          'username': str('clerk-$suffix'),
          'createdAt': timestamp,
        },
        'suppliers/$supplierId': {
          'name': str('Example receiving supplier'),
          'isRegular': {'booleanValue': true},
        },
        for (final id in [dryItem, fermentedItem])
          'inventoryItems/$id': {
            'name': str(
              id == dryItem ? 'Example dried beans' : 'Example fermented beans',
            ),
            'category': str('bean'),
            'variant': str(id == dryItem ? 'dried' : 'fermented'),
            'unit': str('g'),
            'quantityOnHand': integer(0),
            'reorderLevel': integer(0),
          },
        headerPath: {
          'requisitionNo': str(headerId),
          'preparedBy': str(user.uid),
          'preparedByName': str('Receiving clerk'),
          'status': str('purchased'),
          'triggerType': str('urgent_request'),
          'notes': str('Local phone test'),
          'createdAt': timestamp,
        },
        assignmentPath: {
          'consolidatorId': str('example'),
          'consolidatorName': str('Example consolidator'),
          'supplierId': str(supplierId),
          'supplierName': str('Example receiving supplier'),
          'assignedAt': timestamp,
          'status': str('issued'),
        },
        '$assignmentPath/receipts/wet': {
          'receiptNo': str('OR-WET'),
          'itemId': str('wet_cacao_beans_purchase'),
          'itemName': str('Wet cacao beans'),
          'quantity': integer(5000),
          'unitPrice': integer(12000),
          'pricingUnit': str('kg'),
          'kind': str('wetBeans'),
        },
        '$assignmentPath/receipts/dry': {
          'receiptNo': str('OR-DRY'),
          'itemId': str(dryItem),
          'itemName': str('Example dried beans'),
          'quantity': integer(3000),
          'unitPrice': integer(16000),
          'pricingUnit': str('kg'),
        },
      });

      final repo = RequisitionsRepository(db);
      final inventory = InventoryRepository(db);
      final actor = (await UsersRepository(db).getUser(user.uid))!;
      final header = (await repo.getRequisition(headerId))!;
      final assignment = (await repo.getAssignment(headerId, assignmentId))!;
      final wet = (await repo.getReceipt(headerId, assignmentId, 'wet'))!;
      final dry = (await repo.getReceipt(headerId, assignmentId, 'dry'))!;
      const weights = WetPickupWeights(
        goodPodWeightG: 30000,
        defectivePodWeightG: 2000,
        hiddenDefectWeightG: 1000,
        extractedBeanWeightG: 8000,
      );
      await expectLater(
        repo.recordWetPickupInspection(
          headerId,
          assignment,
          actor,
          weights,
          receiptId: dry.id,
        ),
        throwsStateError,
      );
      await repo.recordWetPickupInspection(
        headerId,
        assignment,
        actor,
        weights,
        receiptId: wet.id,
      );
      final inspected = (await repo.getAssignment(headerId, assignmentId))!;
      final inspectionId = inspected.wetPickupInspectionId!;
      final inspection = (await QualityRepository(db)
          .getInspection(inspectionId))!;
      expect(inspection.pickupAssignmentId, assignmentId);
      expect(inspection.wetPickup?.receiptId, wet.id);
      expect(inspection.totalWeightG, 32000);
      expect(inspection.defectiveWeightG, 3000);
      expect(inspection.wetPickup?.weights.adjustedGoodWeightG, 29000);
      expect(inspection.defectRateBps, 937);
      final history = await repo
          .watchPickupInspections(headerId, assignmentId)
          .firstWhere(
            (entries) => entries.any((entry) => entry.id == inspectionId),
          );
      expect(history.single.wetPickup?.weights.extractedBeanWeightG, 8000);
      final supplier = (await db.collection('suppliers').doc(supplierId).get())
          .data()!;
      expect(supplier['lastQualityWriteId'], inspectionId);
      expect(supplier['defectRateBps'], 937);
      final activity =
          (await db
                  .collection('activityLogs')
                  .doc('pickup_$inspectionId')
                  .get())
              .data()!;
      expect(activity['newValues']['hiddenDefectWeightG'], 1000);
      await expectLater(
        repo.recordWetPickupInspection(
          headerId,
          assignment,
          actor,
          weights,
          receiptId: wet.id,
        ),
        throwsStateError,
      );
      final wetId = 'wet-$suffix';
      final dryId = 'dry-$suffix';
      expect(
        await repo.recordReceiving(
          header: header,
          assignment: inspected,
          receipt: wet,
          receivingId: wetId,
          quantity: 4750,
          note: 'Supplier confirmed shortage',
          actor: actor,
          boxNumber: 'Box 1',
          durationHours: 144,
          batchCode: 'FB-261211-A1',
        ),
        wetId,
      );
      final wetDoc = db.doc('$assignmentPath/receipts/wet/receivings/$wetId');
      final shortage = (await wetDoc.get()).data()!;
      expect(shortage['purchaseWeightG'], 5000);
      expect(shortage['varianceG'], -250);
      expect(shortage['discrepancyStatus'], 'open');
      await repo.resolveReceivingDiscrepancy(receiving: wetDoc, actor: actor);
      expect((await wetDoc.get()).data()!['discrepancyStatus'], 'resolved');

      await repo.recordReceiving(
        header: header,
        assignment: assignment,
        receipt: dry,
        receivingId: dryId,
        quantity: 3000,
        note: '',
        actor: actor,
        storageLocation: 'R-03',
      );
      final lot = (await db.doc('storageBatches/$dryId').get()).data()!;
      expect(lot['storageLocation'], 'R-03');
      expect(lot['weightG'], 3000);
      expect(
        (await inventory.getStockMovement(lot['stockMovementId'] as String))!
            .storageBatchId,
        dryId,
      );

      final batch = (await inventory.getFermentationBatch(wetId))!;
      expect(batch.varianceG, -250);
      final firstDryingId = await inventory.moveBatchToDrying(
        source: batch,
        destination: (await inventory.getInventoryItem(fermentedItem))!,
        rackNumber: '1',
        afterFermentationG: 2500,
        userId: user.uid,
      );
      expect((await inventory.getFermentationBatch(wetId))!.dryingRunId, firstDryingId);
      await inventory.moveDryingToRack(
        run: (await inventory.getDryingRun(firstDryingId))!,
        destination: (await inventory.getInventoryItem(fermentedItem))!,
        afterDryingG: 2000,
        userId: user.uid,
      );

      const paymentAssignmentId = 'wet-payment';
      await seed({
        '$headerPath/items/wet-payment-line': {
          'itemId': str('wet_cacao_beans_purchase'),
          'itemName': str('Wet cacao beans'),
          'quantityRequested': integer(5000),
          'estimatedUnitPrice': integer(12000),
          'pricingUnit': str('kg'),
          'kind': str('wetBeans'),
        },
        '$headerPath/assignments/$paymentAssignmentId': {
          'consolidatorId': str('example'),
          'consolidatorName': str('Example consolidator'),
          'supplierId': str(supplierId),
          'supplierName': str('Example receiving supplier'),
          'assignedAt': timestamp,
          'status': str('issued'),
          'receiptIds': {
            'arrayValue': {'values': []},
          },
        },
      });
      final purchase = (await repo.getAssignment(
        headerId,
        paymentAssignmentId,
      ))!;
      await repo.recordWetPickupInspection(
        headerId,
        purchase,
        actor,
        weights,
        wetLineId: 'wet-payment-line',
      );
      final inspectedPurchase = (await repo.getAssignment(
        headerId,
        paymentAssignmentId,
      ))!;
      final qaId = inspectedPurchase.wetPickupInspectionId!;
      Future<void> pay(int grams) => repo.addReceipts(
        headerId,
        inspectedPurchase,
        actor: actor,
        receiptNo: 'OR-WET-PAY',
        pickupInspectionId: qaId,
        lines: [
          AssignmentReceipt(
            id: '',
            receiptNo: 'OR-WET-PAY',
            itemId: 'wet_cacao_beans_purchase',
            itemName: 'Wet cacao beans',
            quantity: grams,
            unitPrice: 12000,
            pricingUnit: 'kg',
            kind: 'wetBeans',
          ),
        ],
      );
      await expectLater(pay(5000), throwsStateError);
      await pay(8000);
      await expectLater(pay(8000), throwsStateError);
      final paidReceipt = (await repo.getReceipt(
        headerId,
        paymentAssignmentId,
        'wet-$qaId',
      ))!;
      expect(paidReceipt.pickupInspectionId, qaId);
      expect(paidReceipt.quantity, 8000);
      expect(
        (await repo.getAssignment(
          headerId,
          paymentAssignmentId,
        ))?.receiptTotalCentavos,
        96000,
      );
      final evidence = Uint8List.fromList([255, 216, 255, 217]);
      await repo.recordPurchaseEvidence(
        headerId,
        inspectedPurchase,
        actor,
        PurchaseEvidenceKind.wetSupplierConfirmation,
        evidence,
        signer: 'Example Receiving Supplier',
      );
      expect(
        (await repo.loadPurchaseEvidence(
          headerId,
          paymentAssignmentId,
          PurchaseEvidenceKind.wetSupplierConfirmation,
        ))?.signer,
        'Example Receiving Supplier',
      );
      await repo.recordPurchaseEvidence(
        headerId,
        inspectedPurchase,
        actor,
        PurchaseEvidenceKind.receipt,
        evidence,
        receiptId: paidReceipt.id,
      );
      await repo.recordSupplierNotice(
        headerId,
        inspectedPurchase,
        actor,
        SupplierNoticeKind.wetPickupCopy,
        SupplierContactMethod.call,
        'Example Receiving Supplier',
      );
      expect(
        (await repo.loadSupplierNotice(
          headerId,
          paymentAssignmentId,
          SupplierNoticeKind.wetPickupCopy,
        ))?.method,
        SupplierContactMethod.call,
      );

      final paidReceivingId = 'paid-wet-$suffix';
      Future<String?> deliverPaidWet({String box = 'Box 2'}) =>
          repo.recordReceiving(
            header: header,
            assignment: inspectedPurchase,
            receipt: paidReceipt,
            receivingId: paidReceivingId,
            quantity: 8000,
            note: '',
            actor: actor,
            boxNumber: box,
            durationHours: 144,
            batchCode: 'FB-261211-A2',
          );
      final eventPath =
          '$headerPath/assignments/$paymentAssignmentId/receipts/${paidReceipt.id}/receivings';
      await db.disableNetwork();
      final pending = db
          .collection(eventPath)
          .snapshots(includeMetadataChanges: true)
          .firstWhere(
            (snapshot) => snapshot.docs.any(
              (doc) =>
                  doc.id == paidReceivingId && doc.metadata.hasPendingWrites,
            ),
          );
      final delivery = deliverPaidWet();
      try {
        await Future.any([
          pending.timeout(const Duration(seconds: 20)).then((_) {}),
          delivery.then(
            (_) => throw StateError('Offline delivery did not queue.'),
          ),
        ]);
      } finally {
        await db.enableNetwork();
      }
      expect(await delivery, paidReceivingId);
      expect(await deliverPaidWet(), paidReceivingId);
      await expectLater(deliverPaidWet(box: 'Box 1'), throwsStateError);
      expect(
        (await db.collection(eventPath).get()).docs.single.id,
        paidReceivingId,
      );
      final paidBatch = (await inventory.getFermentationBatch(
        paidReceivingId,
      ))!;
      expect(paidBatch.purchaseWeightG, 8000);
      expect(paidBatch.varianceG, 0);
      final paidDryingId = await inventory.moveBatchToDrying(
        source: paidBatch,
        destination: (await inventory.getInventoryItem(fermentedItem))!,
        rackNumber: '2',
        afterFermentationG: 6300,
        userId: user.uid,
      );
      expect((await inventory.getFermentationBatch(paidReceivingId))?.dryingRunId, paidDryingId);
      await inventory.moveDryingToRack(
        run: (await inventory.getDryingRun(paidDryingId))!,
        destination: (await inventory.getInventoryItem(fermentedItem))!,
        afterDryingG: 5000,
        userId: user.uid,
      );
    },
  );
}
