// Start Auth and Firestore emulators for demo-cacao-req before running on Android.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cacao_app_prototype/core/staff_session.dart';
import 'package:cacao_app_prototype/main.dart';
import 'package:integration_test/integration_test.dart';
import 'package:cacao_app_prototype/data/requisitions_repository.dart';
import 'package:cacao_app_prototype/data/inventory_repository.dart';
import 'package:cacao_app_prototype/data/quality_repository.dart';
import 'package:cacao_app_prototype/data/users_repository.dart';
import 'package:cacao_app_prototype/features/requisitions/requisition_number.dart';
import 'package:cacao_app_prototype/features/requisitions/scan_capture_service.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';
import 'package:cacao_app_prototype/models/requisition_item.dart';
import 'package:cacao_app_prototype/models/requisition_assignment.dart';
import 'package:cacao_app_prototype/models/assignment_receipt.dart';
import 'package:cacao_app_prototype/models/pickup_inspection.dart';
import 'package:cacao_app_prototype/models/consolidator.dart';
import 'package:cacao_app_prototype/models/supplier.dart';
import 'package:cacao_app_prototype/models/supplier_quote.dart';

const host = String.fromEnvironment('EMULATOR_HOST', defaultValue: '10.0.2.2');
const authPort = int.fromEnvironment('AUTH_EMULATOR_PORT', defaultValue: 9099);
const firestorePort = int.fromEnvironment(
  'FIRESTORE_EMULATOR_PORT',
  defaultValue: 8080,
);
const project = 'demo-cacao-req';

Future<void> seed(Map<String, Map<String, dynamic>> docs) async {
  final client = HttpClient();
  const root = 'projects/$project/databases/(default)/documents';
  try {
    final req = await client.postUrl(
      Uri.parse('http://$host:$firestorePort/v1/$root:commit'),
    );
    req.headers.contentType = ContentType.json;
    req.headers.set('Authorization', 'Bearer owner');
    req.write(
      jsonEncode({
        'writes': [
          for (final entry in docs.entries)
            {
              'update': {'name': '$root/${entry.key}', 'fields': entry.value},
            },
        ],
      }),
    );
    final response = await req.close();
    final message = await utf8.decoder.bind(response).join();
    expect(response.statusCode, 200, reason: message);
  } finally {
    client.close();
  }
}

Map<String, String> str(String v) => {'stringValue': v};
Map<String, String> integer(int v) => {'integerValue': v.toString()};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'SQLite numbering survives restart and offline draft, edit and submit sync atomically',
    (tester) async {
      final app = await Firebase.initializeApp(
        name: 'req-test',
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
      final stamp = DateTime.now().microsecondsSinceEpoch.toString();
      final email = 'officer-$stamp@example.test';
      final user = (await auth.createUserWithEmailAndPassword(
        email: email,
        password: 'local-test-123',
      )).user!;
      final time = {'timestampValue': DateTime.now().toUtc().toIso8601String()};
      final legacy = 'legacy-$stamp';
      await seed({
        'users/${user.uid}': {
          'role': str('procurement_officer'),
          'name': str('Test buyer'),
          'email': str(email),
          'username': str('buyer'),
          'createdAt': time,
        },
        'requisitions/$legacy': {
          'requisitionNo': str(legacy),
          'triggerType': str('weekly_schedule'),
          'preparedBy': str(user.uid),
          'preparedByName': str('Test buyer'),
          'status': str('draft'),
          'notes': str(''),
          'createdAt': time,
        },
        for (var i = 0; i < 53; i++)
          'requisitions/$legacy/items/line$i': {
            'itemId': str('stock$i'),
            'itemName': str('Item $i'),
            'quantityRequested': integer(1),
            'estimatedUnitPrice': integer(101),
          },
        for (var i = 0; i < 53; i++)
          'inventoryItems/android-stock$i': {
            'name': str('Android stock ${i.toString().padLeft(2, '0')}'),
            'category': str('packaging'),
            'variant': str('sticker'),
            'sizeG': {'nullValue': null},
            'unit': str('pcs'),
            'quantityOnHand': integer(i == 52 ? 1 : 3),
            'reorderLevel': integer(1),
          },
      });
      final repo = RequisitionsRepository(db);
      final users = UsersRepository(db);
      final actor = (await users.getUser(user.uid))!;
      final legacyHeader = (await repo.getRequisition(legacy))!;
      expect((await repo.loadComplete(legacyHeader)).lines.length, 53);
      final inventory = await InventoryRepository(db).loadCatalog();
      expect(
        inventory.items.any(
          (i) =>
              i.id == 'android-stock52' && i.quantityOnHand <= i.reorderLevel,
        ),
        isTrue,
      );
      final dir = await Directory.systemTemp.createTemp('requisition-test');
      final numbers = RequisitionNumbers(
        (code) => repo.claimDeviceCode(code, user.uid),
        databaseDirectory: dir.path,
      );
      await numbers.prepare();
      final initial = await Future.wait(
        List.generate(5, (_) => numbers.next()),
      );
      expect(initial.toSet().length, 5);
      await numbers.close();
      await db.disableNetwork();
      final reopened = RequisitionNumbers(
        (_) => throw StateError('Offline registration attempted'),
        databaseDirectory: dir.path,
      );
      final number = await reopened.next();
      expect(number.split('-')[1], initial.first.split('-')[1]);
      expect(number.endsWith('-0006'), isTrue);
      final quoteNumber = await reopened.next();
      await reopened.close();
      final lines = List.generate(
        53,
        (i) => RequisitionItem(
          id: 'line$i',
          itemId: 'stock$i',
          itemName: 'Item $i',
          quantityRequested: i + 1,
          estimatedUnitPrice: 123,
        ),
      );
      final create = repo.createDraft(
        number: number,
        actor: actor,
        trigger: RequisitionTriggerType.urgentRequest,
        notes: 'Initial',
        lines: lines,
      );
      final pending = await repo
          .watchList(RequisitionStatus.draft)
          .firstWhere(
            (rows) => rows.any((r) => r.requisition.id == number && r.pending),
          );
      final header = pending
          .firstWhere((r) => r.requisition.id == number)
          .requisition;
      final draft = await repo.loadComplete(header);
      expect(draft.lines.length, 53);
      final edited = [
        ...lines.skip(1),
        const RequisitionItem(
          id: 'added',
          itemId: 'extra',
          itemName: 'Extra',
          quantityRequested: 2,
          estimatedUnitPrice: 456,
        ),
      ];
      final edit = repo.editDraft(
        draft,
        actor,
        header.triggerType,
        'Updated',
        edited,
      );
      final updated = await repo
          .watchEntry(number)
          .where((e) => e?.requisition.revision == 2)
          .first;
      final ready = await repo.loadComplete(updated!.requisition);
      final submit = repo.submit(ready, actor);
      final local = await repo
          .watchEntry(number)
          .where((e) => e?.requisition.status == RequisitionStatus.submitted)
          .first;
      expect(local!.pending, isTrue);
      await db.enableNetwork();
      await Future.wait([create, edit, submit]);
      final confirmed = await repo
          .watchEntry(number)
          .where((e) => e != null && !e.pending)
          .first;
      expect(confirmed!.requisition.status, RequisitionStatus.submitted);
      expect(confirmed.requisition.notes, 'Updated');
      final stored = await repo.loadComplete(confirmed.requisition);
      expect(stored.lines.map((l) => l.id), edited.map((l) => l.id));
      expect(await repo.getItem(number, 'line0'), isNull);
      final logs = await users.activityLogs
          .where('userId', isEqualTo: actor.uid)
          .where('entityId', isEqualTo: number)
          .get();
      expect(logs.docs.map((doc) => doc.data().action).toSet(), {
        'create',
        'submit',
      });
      final picture = ui.PictureRecorder();
      final canvas = ui.Canvas(picture);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 100, 100),
        ui.Paint()..color = const ui.Color(0xff775533),
      );
      final image = await picture.endRecording().toImage(100, 100);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final source = File('${dir.path}/review-page.png');
      await source.writeAsBytes(png!.buffer.asUint8List());
      final compressed = await ScanCaptureService.compressPage(source.path);
      expect(compressed.length, lessThanOrEqualTo(400000));
      expect(compressed.take(2), [255, 216]);
      final managerEmail = 'manager-$stamp@example.test';
      final managerUser = (await auth.createUserWithEmailAndPassword(
        email: managerEmail,
        password: 'local-test-123',
      )).user!;
      await seed({
        'users/${managerUser.uid}': {
          'role': str('manager'),
          'name': str('Paper manager'),
          'email': str(managerEmail),
          'username': str('manager'),
          'createdAt': time,
        },
      });
      final manager = (await users.getUser(managerUser.uid))!;
      await db.disableNetwork();
      final approved = repo.recordDecision(
        confirmed.requisition,
        manager,
        decision: ReviewDecision.approved,
        reviewerName: 'Paper manager',
        decidedAt: DateTime.now(),
        remarks: 'Signed on paper',
        pages: [compressed, compressed],
      );
      final localApproval = await repo
          .watchEntry(number)
          .firstWhere(
            (entry) => entry?.requisition.status == RequisitionStatus.approved,
          );
      expect(localApproval!.pending, isTrue);
      await db.enableNetwork();
      await approved;
      await auth.signInWithEmailAndPassword(
        email: email,
        password: 'local-test-123',
      );
      final review = await repo.getReview(number, 'round-4');
      expect(review?.scanIds.length, 2);
      final firstPage = await repo.getScan(review!.scanIds.first);
      expect(firstPage?.page, 1);
      await seed({
        'consolidators/android-c1': {
          'name': str('Test consolidator'),
          'isActive': {'booleanValue': true},
        },
        'suppliers/walkin': {
          'name': str('Walk-in market'),
          'isRegular': {'booleanValue': false},
        },
      });
      final approvedHeader = (await repo.getRequisition(number))!;
      const consolidator = Consolidator(
        id: 'android-c1',
        name: 'Test consolidator',
        isActive: true,
      );
      const supplier = Supplier(
        id: 'walkin',
        name: 'Walk-in market',
        isRegular: false,
      );
      await db.disableNetwork();
      final assign = repo.assign(approvedHeader, actor, consolidator, supplier);
      final assignedHeader =
          (await repo
                  .watchEntry(number)
                  .firstWhere((entry) => entry?.requisition.revision == 5))!
              .requisition;
      final assignment = (await repo.loadAssignments(assignedHeader)).single;
      final cash = repo.issueCash(
        number,
        assignment,
        supplier,
        actor,
        amountIssued: 1000,
        issuedByName: 'Paper cashier',
      );
      final issued = await repo
          .assignments(number)
          .doc(assignment.id)
          .snapshots()
          .map((doc) => doc.data())
          .firstWhere((value) => value?.status == AssignmentStatus.issued);
      final receiptWrite = repo.addReceipts(
        number,
        issued!,
        actor: actor,
        receiptNo: 'OR-ANDROID',
        lines: const [
          AssignmentReceipt(
            id: '',
            receiptNo: '',
            itemId: 'android-stock0',
            itemName: 'Android stock 00',
            quantity: 5,
            unitPrice: 100,
          ),
          AssignmentReceipt(
            id: '',
            receiptNo: '',
            itemId: 'android-stock1',
            itemName: 'Android stock 01',
            quantity: 2,
            unitPrice: 150,
          ),
        ],
      );
      final withReceipts = await repo
          .assignments(number)
          .doc(assignment.id)
          .snapshots()
          .map((doc) => doc.data())
          .firstWhere((value) => value?.receiptIds?.length == 2);
      final purchase = repo.markPurchased(assignedHeader, actor);
      final purchased =
          (await repo
                  .watchEntry(number)
                  .firstWhere(
                    (entry) =>
                        entry?.requisition.status ==
                        RequisitionStatus.purchased,
                  ))!
              .requisition;
      final reconcile = repo.reconcile(
        purchased,
        withReceipts!,
        actor,
        amountReturned: 200,
        reconciledByName: 'Paper cashier',
      );
      final localReconcile = await repo
          .watchEntry(number)
          .firstWhere(
            (entry) =>
                entry?.requisition.status == RequisitionStatus.reconciled,
          );
      expect(localReconcile!.pending, isTrue);
      await db.enableNetwork();
      await Future.wait([assign, cash, receiptWrite, purchase, reconcile]);
      final finalHeader = (await repo.getRequisition(number))!;
      expect(finalHeader.status, RequisitionStatus.reconciled);
      expect(finalHeader.openAssignmentCount, 0);
      expect(
        (await InventoryRepository(db).getInventoryItem('android-stock0'))!
            .quantityOnHand,
        3,
      );
      expect(
        (await InventoryRepository(db).getInventoryItem('android-stock1'))!
            .quantityOnHand,
        3,
      );
      final firstReceipt = (await repo.getReceipt(
        number,
        assignment.id,
        withReceipts.receiptIds!.first,
      ))!;
      final secondReceipt = (await repo.getReceipt(
        number,
        assignment.id,
        withReceipts.receiptIds!.last,
      ))!;
      final receivingQueue = await repo.loadReceivingQueue();
      expect(
        receivingQueue.where((line) => line.header.id == number).length,
        2,
      );
      await repo.recordReceiving(
        header: finalHeader,
        assignment: (await repo.getAssignment(number, assignment.id))!,
        receipt: firstReceipt,
        receivingId: 'android-delivery-1',
        quantity: 5,
        note: 'Accepted',
        actor: actor,
      );
      await repo.recordReceiving(
        header: finalHeader,
        assignment: (await repo.getAssignment(number, assignment.id))!,
        receipt: secondReceipt,
        receivingId: 'android-delivery-2',
        quantity: 2,
        note: 'Accepted',
        actor: actor,
      );
      expect(
        (await repo.loadReceivingQueue()).where(
          (line) => line.header.id == number,
        ),
        isEmpty,
      );
      expect(
        (await InventoryRepository(db).getInventoryItem('android-stock0'))!
            .quantityOnHand,
        8,
      );
      expect(
        (await InventoryRepository(db).getInventoryItem('android-stock1'))!
            .quantityOnHand,
        5,
      );
      expect(
        (await InventoryRepository(db).stockMovements
                .doc('purchase_${assignment.id}_android-delivery-1')
                .get())
            .exists,
        isTrue,
      );
      await expectLater(
        repo.reconcile(
          finalHeader,
          withReceipts,
          actor,
          amountReturned: 200,
          reconciledByName: 'Again',
        ),
        throwsStateError,
      );
      expect(
        () => repo.recordDecision(
          confirmed.requisition,
          actor,
          decision: ReviewDecision.returnedForRevision,
          reviewerName: 'Officer',
          decidedAt: DateTime.now(),
          remarks: 'Needs changes',
          pages: [],
        ),
        throwsStateError,
      );
      const dryLine = RequisitionItem(
        id: 'dry-line',
        itemId: 'android-dried',
        itemName: 'Dried cacao beans',
        quantityRequested: 20000,
        estimatedUnitPrice: 10000,
        pricingUnit: 'kg',
        kind: 'dryBeans',
      );
      final drySeller = Supplier(
        id: 'android-dry-seller-$stamp',
        name: 'Santiago Cacao Farm',
        isRegular: false,
        isApproved: true,
      );
      await seed({
        'inventoryItems/${dryLine.itemId}': {
          'name': str(dryLine.itemName),
          'category': str('bean'),
          'variant': str('dried'),
          'unit': str('g'),
          'quantityOnHand': integer(2000),
          'reorderLevel': integer(1000),
        },
        'suppliers/${drySeller.id}': {
          'name': str(drySeller.name),
          'isRegular': {'booleanValue': false},
          'isApproved': {'booleanValue': true},
        },
      });
      await repo.createDraft(
        number: quoteNumber,
        actor: actor,
        trigger: RequisitionTriggerType.urgentRequest,
        notes: '',
        lines: [dryLine],
      );
      await repo.submit(
        await repo.loadComplete((await repo.getRequisition(quoteNumber))!),
        actor,
      );
      await auth.signInWithEmailAndPassword(
        email: managerEmail,
        password: 'local-test-123',
      );
      await repo.recordDecision(
        (await repo.getRequisition(quoteNumber))!,
        manager,
        decision: ReviewDecision.approved,
        reviewerName: 'Paper manager',
        decidedAt: DateTime.now(),
        remarks: '',
        pages: [compressed],
      );
      await auth.signInWithEmailAndPassword(
        email: email,
        password: 'local-test-123',
      );
      await repo.assign(
        (await repo.getRequisition(quoteNumber))!,
        actor,
        consolidator,
        drySeller,
        dryLine: dryLine,
      );
      final dryAssignment = (await repo.loadAssignments(
        (await repo.getRequisition(quoteNumber))!,
      )).single;
      await repo.requestQuote(
        quoteNumber,
        dryAssignment,
        drySeller,
        actor,
        quantityG: 20000,
        notes: 'Requested a price for twenty kilograms',
      );
      final requestedQuote =
          (await repo
                  .watchQuotes(quoteNumber, dryAssignment.id)
                  .firstWhere((quotes) => quotes.isNotEmpty))
              .single;
      expect(requestedQuote.status, QuoteStatus.requested);
      await repo.agreeQuote(
        quoteNumber,
        dryAssignment,
        requestedQuote,
        quantityG: 18000,
        pricePerKg: 10000,
        agreementReference: 'Signed Q-27',
      );
      final selectedAssignment = (await repo.getAssignment(
        quoteNumber,
        dryAssignment.id,
      ))!;
      expect(selectedAssignment.agreedQuoteId, requestedQuote.id);
      await repo.issueCash(
        quoteNumber,
        selectedAssignment,
        drySeller,
        actor,
        amountIssued: 180000,
        issuedByName: 'Paper cashier',
      );
      final pickupAssignment = (await repo.getAssignment(
        quoteNumber,
        dryAssignment.id,
      ))!;
      Future<void> recordDryReceipt(
        RequisitionAssignment assignment,
        int grams, {
        String? inspectionId,
      }) => repo.addReceipts(
        quoteNumber,
        assignment,
        actor: actor,
        pickupInspectionId: inspectionId,
        receiptNo: 'OR-27',
        lines: [
          AssignmentReceipt(
            id: '',
            receiptNo: 'OR-27',
            itemId: dryLine.itemId,
            itemName: dryLine.itemName,
            quantity: grams,
            unitPrice: 10000,
            pricingUnit: 'kg',
          ),
        ],
      );
      await expectLater(
        recordDryReceipt(pickupAssignment, 18000),
        throwsStateError,
      );
      final pickup = PickupInspectionResult(
        totalWeightG: 18000,
        rejectedWeightG: 1000,
        moldWeightG: 500,
        insectWeightG: 300,
        foreignMatterWeightG: 200,
        moistureIssue: true,
        replacementRequired: true,
        supplierSignatureName: 'Pickup seller',
        signatureJpeg: compressed,
      );
      await repo.recordPickupInspection(
        quoteNumber,
        pickupAssignment,
        actor,
        pickup,
      );
      await expectLater(
        repo.recordPickupInspection(
          quoteNumber,
          pickupAssignment,
          actor,
          pickup,
        ),
        throwsStateError,
      );
      final inspectionAssignment = (await repo.getAssignment(
        quoteNumber,
        dryAssignment.id,
      ))!;
      final originalPickup =
          (await repo
                  .watchPickupInspections(quoteNumber, dryAssignment.id)
                  .firstWhere((entries) => entries.isNotEmpty))
              .single;
      expect(inspectionAssignment.latestPickupInspectionId, originalPickup.id);
      expect(originalPickup.pickup?.quoteId, requestedQuote.id);
      expect(originalPickup.pickup?.result.moldWeightG, 500);
      expect(originalPickup.pickup?.result.insectWeightG, 300);
      expect(originalPickup.pickup?.result.foreignMatterWeightG, 200);
      expect(originalPickup.pickup?.result.moistureIssue, isTrue);
      expect(originalPickup.pickup?.result.acceptedWeightG, 17000);
      expect(
        originalPickup.pickup?.result.outcome,
        PickupOutcome.partiallyAccepted,
      );
      expect(originalPickup.defectRateBps, 555);
      expect(
        await repo.loadPickupAcknowledgment(originalPickup.id),
        compressed,
      );
      expect(originalPickup.receiptPath, isNull);

      await expectLater(
        recordDryReceipt(
          inspectionAssignment,
          17000,
          inspectionId: originalPickup.id,
        ),
        throwsStateError,
      );

      await repo.recordPickupInspection(
        quoteNumber,
        (await repo.getAssignment(quoteNumber, dryAssignment.id))!,
        actor,
        const PickupInspectionResult(totalWeightG: 500, rejectedWeightG: 0),
      );
      final history = await repo
          .watchPickupInspections(quoteNumber, dryAssignment.id)
          .firstWhere((entries) => entries.length == 2);
      expect(history, hasLength(2));
      expect(history.first.pickup?.reinspectionOf, originalPickup.id);
      expect(history.first.pickup?.previousInspectionId, originalPickup.id);
      expect(history.first.pickup?.receiptId, isNull);
      expect(history.first.pickup?.result.outcome, PickupOutcome.accepted);
      final samples = await QualityRepository(db).recentSamples(drySeller.id);
      expect(samples, hasLength(2));
      final sellerData =
          (await db.collection('suppliers').doc(drySeller.id).get()).data()!;
      expect(sellerData['defectRateBps'], 540);
      expect(sellerData['lastQualityWriteId'], history.first.id);
      final pickupLog = await db
          .collection('activityLogs')
          .doc('pickup_${originalPickup.id}')
          .get();
      expect(pickupLog.data()?['newValues']['quoteId'], requestedQuote.id);

      final readyToPay = (await repo.getAssignment(
        quoteNumber,
        dryAssignment.id,
      ))!;
      await expectLater(
        recordDryReceipt(readyToPay, 18000, inspectionId: history.first.id),
        throwsStateError,
      );
      await recordDryReceipt(readyToPay, 17500, inspectionId: history.first.id);
      await expectLater(
        recordDryReceipt(readyToPay, 17500, inspectionId: history.first.id),
        throwsStateError,
      );
      final dryReceipt = await repo.getReceipt(
        quoteNumber,
        dryAssignment.id,
        requestedQuote.id,
      );
      expect(dryReceipt?.quoteId, requestedQuote.id);
      expect(dryReceipt?.quantity, 17500);
      expect(dryReceipt?.unitPrice, 10000);
      expect(dryReceipt?.pickupInspectionId, history.first.id);
      final paid = (await repo.getAssignment(quoteNumber, dryAssignment.id))!;
      expect(paid.receiptTotalCentavos, 175000);
      await repo.markPurchased(
        (await repo.getRequisition(quoteNumber))!,
        actor,
      );
      await repo.reconcile(
        (await repo.getRequisition(quoteNumber))!,
        paid,
        actor,
        amountReturned: 5000,
        reconciledByName: 'Paper cashier',
      );
      expect(
        (await repo.getAssignment(
          quoteNumber,
          dryAssignment.id,
        ))?.cashDifferenceCentavos,
        0,
      );
      await dir.delete(recursive: true);

      // Exercise the same session gate and dashboard route used on a staff device.
      await auth.signOut();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithValue(auth),
            firestoreProvider.overrideWithValue(db),
          ],
          child: const CacaoApp(),
        ),
      );
      Future<void> waitFor(Finder finder) async {
        final deadline = DateTime.now().add(const Duration(seconds: 30));
        while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(finder, findsWidgets);
      }

      final login = find.widgetWithText(ElevatedButton, 'Log in');
      await waitFor(login);
      await tester.pump(const Duration(seconds: 4));
      await tester.enterText(find.byType(TextField).first, email);
      await tester.enterText(find.byType(TextField).last, 'local-test-123');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(login);
      await tester.tap(login);
      final cabinet = find.text('Requisitions');
      await waitFor(cabinet);
      await tester.ensureVisible(cabinet);
      await tester.tap(cabinet);
      await waitFor(find.text(number));
      await tester.tap(find.text(number));
      await waitFor(find.text('Notes: Updated'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Save/share as PDF'), 500);
      expect(find.text('Print'), findsOneWidget);
      expect(find.text('Edit draft'), findsNothing);
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
