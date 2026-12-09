# Cacao Origin

## 1. Project overview

Cacao Origin is an Android-first Flutter prototype for a tablea (cacao) producer. It is designed for administrators and procurement officers who need to connect stock on hand with purchasing decisions, supplier inspections and expected harvests.

| Area | Implemented in this checkout | Planned |
|---|---|---|
| Staff access | Animated splash and login form. Tapping **Log in** navigates directly to the dashboard. | Firebase Auth sign-in and role-aware access. |
| Operations UI | Dashboard, supplier cards and harvest outlook use sample data. Manage Inventory has a title and an empty body. The process form and monitoring screen exist outside the registered routes. | Repository-backed inventory, purchasing, fermentation, inspections and forecasts. |
| Persistence | Android initializes Firebase and enables persistent Firestore caching with unlimited cache size. The data layer has 19 typed models and six read-only repositories. | Offline-capable client writes and Riverpod integration. Current screens use local widget state and do not call the repositories. |

The forecast export, process save and telemetry sync actions display messages. PDF generation, batch persistence and device telemetry are outside the implemented prototype.

## 2. Tech stack

Package `cacao_app_prototype`, version `1.0.0+1`. Verified locally with **Flutter 3.50.0 stable** and **Dart 3.14.0**. The manifest requires Dart `^3.14.0`. The Android Java and Kotlin compilation target is 17. [Manifest](pubspec.yaml) · [Locked versions](pubspec.lock) · [Android build](android/app/build.gradle.kts)

| Dependency | Manifest / resolved | Purpose and current use |
|---|---|---|
| `flutter` | Flutter SDK | Widgets, navigation, animation and Material theming. |
| `material_ui` | `^1.1.0` / `1.11.1` | Provides the UI imports used in the app and screens. |
| `cupertino_icons` | `^1.0.8` / `1.0.9` | Cupertino icon font dependency. |
| `firebase_core` | `^5.2.0` / `5.2.0` | Initializes the configured Android Firebase app. |
| `cloud_firestore` | `^7.2.0` / `7.2.0` | Document types, offline cache, typed reads and snapshot streams. |
| `firebase_auth` | `^7.1.0` / `7.1.0` | Authentication SDK. The login form has no Auth call yet. |
| `firebase_app_check` | `^0.5.2` / `0.5.2` | App attestation SDK. The app has no activation call. |
| `flutter_test` (dev) | Flutter SDK | Widget and Dart tests. |
| `flutter_lints` (dev) | `^6.0.0` / `6.0.0` | Analyzer rules imported by `analysis_options.yaml`. |

The project targets Firebase Spark. Cloud Functions, Cloud Storage for Firebase, FCM push, SMS and billing-dependent services are outside the project scope. Scan pages use Firestore documents.

## 3. Project structure

```text
lib/
├── main.dart                         Android Firebase startup, cache, app theme and routes
├── firebase_options.dart             Generated FlutterFire options for Android
├── core/
│   ├── theme/                        app_colors.dart palette and app_theme.dart Material 3 theme
│   └── widgets/                      cabinet_card.dart, cacao_seed_widget.dart, status_badge.dart
├── data/                             Six repositories, one *_repository.dart file per group (§5)
├── models/                           One Dart file per document type, plus firestore_enums.dart (§4)
└── features/
    ├── splash/presentation/          splash_screen.dart — animated entry and login form
    ├── home/presentation/            home_screen.dart — dashboard and navigation
    ├── inventory/presentation/       inventory_screen.dart — inventory placeholder
    ├── suppliers/presentation/       suppliers_screen.dart — sample supplier quality cards
    ├── forecast/presentation/        forecast_screen.dart — sample harvest outlook
    ├── process/presentation/         process_screen.dart — local batch-entry demo
    └── monitoring/presentation/      monitoring_screen.dart — sample batch telemetry
```

Registered routes are `/`, `/home`, `/inventory`, `/suppliers` and `/forecast`. The shared widgets provide a tappable dashboard card, a painted cacao seed and a status badge. [App entry point](lib/main.dart)

## 4. Data layer

### Collections and document keys

The paths below identify individual documents across **15 top-level collections and four nested subcollections**. Braces mark document IDs. The key column names the Dart property read from `snapshot.id`. Every serializer omits this property from the stored fields.

| Model | Document path | Dart document key | Purpose |
|---|---|---|---|
| [AppUser](lib/models/app_user.dart) | `users/{uid}` | `String uid` | Staff identity and role used by the rules. |
| [UsernameEntry](lib/models/username_entry.dart) | `usernames/{username}` | `String username` | Resolve an exact username to an account. |
| [AppSetting](lib/models/app_setting.dart) | `settings/{key}` | `SettingKey key` | Numeric configuration, keyed by setting name. |
| [ActivityLog](lib/models/activity_log.dart) | `activityLogs/{id}` | `String id` | Append-only event with optional before/after values. |
| [InventoryItem](lib/models/inventory_item.dart) | `inventoryItems/{id}` | `String id` | Stock definition, cached balance and reorder level. |
| [StockMovement](lib/models/stock_movement.dart) | `stockMovements/{id}` | `String id` | One incoming or outgoing stock entry. |
| [FermentationBatch](lib/models/fermentation_batch.dart) | `fermentationBatches/{id}` | `String id` | Wet-bean batch, timing and completion yield. |
| [Requisition](lib/models/requisition.dart) | `requisitions/{requisitionId}` | `String id` | Purchase request header, trigger and status. |
| [RequisitionItem](lib/models/requisition_item.dart) | `requisitions/{requisitionId}/items/{id}` | `String id` | Requested item, quantity and estimated unit price. |
| [RequisitionReview](lib/models/requisition_review.dart) | `requisitions/{requisitionId}/reviews/{id}` | `String id` | Recorded decision, named reviewer and evidence. |
| [RequisitionAssignment](lib/models/requisition_assignment.dart) | `requisitions/{requisitionId}/assignments/{assignmentId}` | `String id` | Supplier assignment, cash issuance and reconciliation. |
| [AssignmentReceipt](lib/models/assignment_receipt.dart) | `requisitions/{requisitionId}/assignments/{assignmentId}/receipts/{id}` | `String id` | One purchased item per receipt line. Multiple lines can share a receipt number. |
| [Scan](lib/models/scan.dart) | `scans/{id}` | `String id` | One review page, with MIME type and base64 content. |
| [Supplier](lib/models/supplier.dart) | `suppliers/{id}` | `String id` | Supplier identity, regular status and cached grade. |
| [Consolidator](lib/models/consolidator.dart) | `consolidators/{id}` | `String id` | Purchasing intermediary and active status. |
| [Inspection](lib/models/inspection.dart) | `inspections/{id}` | `String id` | Supplier quality sample, defect weight and grade. |
| [HarvestRecord](lib/models/harvest_record.dart) | `harvestRecords/{id}` | `String id` | Observed supply for one calendar month. |
| [Forecast](lib/models/forecast.dart) | `forecasts/{YYYY-MM}` | `String periodMonth` | Monthly supply forecast, demand and optional actual supply. |
| [StockpileAlert](lib/models/stockpile_alert.dart) | `stockpileAlerts/{forecastId}` | `String forecastId` | Stockpile warning and shortfall snapshot for a forecast month. |

### Stored fields and relationships

Fields sharing a Dart type are grouped together. `?` means nullable. `Timestamp` is the Firestore type. An enum in this table is stored as its string value. Relationships use string IDs, document paths or document ancestry. The converters do not load related documents.

| Model | Stored fields by type | Relationships |
|---|---|---|
| `AppUser` | `String` `name`, `username`, `email`<br>`UserRole` `role`<br>`Timestamp` `createdAt` | `uid` is the Firebase Auth user ID. `username` names the corresponding username lookup. |
| `UsernameEntry` | `String` `email`, `uid` | `uid` → `AppUser`. |
| `AppSetting` | `num` `value`<br>`String` `updatedBy`<br>`Timestamp` `updatedAt` | `updatedBy` → `AppUser`. |
| `ActivityLog` | `String?` `userId`, `entityId`<br>`String` `action`, `entityType`, `description`<br>`Map<String, dynamic>?` `oldValues`, `newValues`<br>`Timestamp` `createdAt` | `userId` → `AppUser` when present. `entityType` and `entityId` describe a target whose collection varies. |
| `InventoryItem` | `String` `name`<br>`InventoryCategory` `category`<br>`InventoryVariant` `variant`<br>`int?` `sizeG`<br>`InventoryUnit` `unit`<br>`int` `quantityOnHand`, `reorderLevel` | Referenced by movements, requisition lines and receipt lines. |
| `StockMovement` | `String` `itemId`, `itemName`, `userId`, `reason`<br>`StockMovementType` `type`<br>`int` `quantity`<br>`String?` `receiptPath`<br>`Timestamp` `createdAt` | `itemId` → `InventoryItem`, `userId` → `AppUser`. Optional `receiptPath` → `AssignmentReceipt`. |
| `FermentationBatch` | `String` `userId`<br>`int` `wetWeightG`, `durationHours`<br>`Timestamp` `startedAt`, `endsAt`<br>`FermentationStatus` `status`<br>`int?` `finalWeightG`<br>`Timestamp?` `completedAt`<br>`String?` `stockMovementId` | `userId` → `AppUser`. Optional `stockMovementId` → completion `StockMovement`. |
| `Requisition` | `String` `requisitionNo`, `preparedBy`, `preparedByName`, `notes`<br>`RequisitionTriggerType` `triggerType`<br>`RequisitionStatus` `status`<br>`Timestamp` `createdAt` | `preparedBy` → `AppUser`. Contains item, review and assignment subcollections. |
| `RequisitionItem` | `String` `itemId`, `itemName`<br>`int` `quantityRequested`, `estimatedUnitPrice` | Parent `Requisition` in path. `itemId` → `InventoryItem`. |
| `RequisitionReview` | `ReviewDecision` `decision`<br>`String` `reviewerName`, `recordedBy`, `remarks`<br>`List<String>` `scanIds`<br>`Timestamp` `decidedAt` | Parent `Requisition` in path. `recordedBy` → `AppUser`, `scanIds` → `Scan` IDs. `reviewerName` is typed text. |
| `RequisitionAssignment` | `String` `consolidatorId`, `consolidatorName`, `supplierId`, `supplierName`<br>`Timestamp` `assignedAt`<br>`AssignmentStatus` `status`<br>`int?` `amountIssued`, `amountReturned`<br>`String?` `issuedByName`, `issuedRecordedBy`, `acknowledgmentReceiptNo`, `reconciledByName`, `reconciledRecordedBy`<br>`Timestamp?` `issuedAt`, `reconciledAt` | Parent `Requisition` in path. `consolidatorId` → `Consolidator`, `supplierId` → `Supplier`. `issuedRecordedBy` and `reconciledRecordedBy` → `AppUser` when present. The corresponding name fields are typed text. |
| `AssignmentReceipt` | `String` `receiptNo`, `itemId`, `itemName`<br>`int` `quantity`, `unitPrice` | Parent `RequisitionAssignment` in path. `itemId` → `InventoryItem`. |
| `Scan` | `String` `requisitionId`, `reviewId`, `mimeType`, `dataBase64`<br>`int` `page`<br>`Timestamp` `createdAt` | `requisitionId` → `Requisition`, `reviewId` → `RequisitionReview` under that requisition. |
| `Supplier` | `String` `name`<br>`String?` `phone`<br>`bool` `isRegular`<br>`SupplierGrade?` `currentGrade` | Referenced by assignments, inspections and optionally harvest records. |
| `Consolidator` | `String` `name`<br>`String?` `phone`<br>`bool` `isActive` | Referenced by assignments. Consolidators do not have a staff role. |
| `Inspection` | `String` `supplierId`, `supplierName`, `inspectedBy`<br>`String?` `receiptPath`<br>`int` `totalWeightG`, `defectiveWeightG`<br>`SupplierGrade` `grade`<br>`Timestamp` `inspectedAt` | `supplierId` → `Supplier`, `inspectedBy` → `AppUser`. Optional `receiptPath` → `AssignmentReceipt`. |
| `HarvestRecord` | `String?` `supplierId`<br>`String` `periodMonth`, `recordedBy`<br>`int` `weightG`<br>`Timestamp` `recordedAt` | `recordedBy` → `AppUser`. Optional `supplierId` → `Supplier`. `periodMonth` groups history by month. |
| `Forecast` | `int?` `calculatedSupplyG`, `actualSupplyG`<br>`int` `predictedSupplyG`, `expectedDemandG`<br>`ForecastSource` `source`<br>`String?` `adjustedBy`, `adjustmentNote`<br>`SeasonType` `seasonType`<br>`Timestamp` `generatedAt` | Optional `adjustedBy` → `AppUser`. The document ID is the month key used by `StockpileAlert`. |
| `StockpileAlert` | `String` `message`<br>`int` `shortfallG`<br>`StockpileAlertStatus` `status`<br>`Timestamp` `createdAt`<br>`String?` `acknowledgedBy`, `requisitionId`<br>`Timestamp?` `acknowledgedAt` | `forecastId` → `Forecast` via document ID. Optional `acknowledgedBy` → `AppUser`, `requisitionId` → `Requisition`. |

Money uses integer **centavos**. Weights use integer **grams**. Inventory quantities and reorder levels use the item's unit (`g` or `pcs`). A monthly key such as `2026-12` is a string. Fields such as `itemName` and `supplierName` preserve display names alongside IDs. **`StockpileAlert.shortfallG` stores the shortfall in grams when the alert fired**. Receipt amounts, cash differences and defect rates have no stored fields.

### Enum values

Each entry gives the Dart member and its exact Firestore string where they differ. Setting keys are used as document IDs. [Shared enums](lib/models/firestore_enums.dart)

| Enum | Members and stored strings |
|---|---|
| `UserRole` | `admin`, `procurementOfficer` → `procurement_officer` |
| `SettingKey` | `alertCoverageThreshold` → `alert_coverage_threshold`, `forecastHorizonMonths` → `forecast_horizon_months`, `gradeAMaxDefect` → `grade_a_max_defect`, `gradeBMaxDefect` → `grade_b_max_defect`, `gradeCMaxDefect` → `grade_c_max_defect` |
| `InventoryCategory` | `bean`, `tablea`, `packaging` |
| `InventoryVariant` | `dried`, `fermented`, `fermentedTablea` → `fermented_tablea`, `regularTablea` → `regular_tablea`, `pouch`, `sticker` |
| `InventoryUnit` | `g`, `pcs` |
| `StockMovementType` | `stockIn` → `in`, `stockOut` → `out` |
| `FermentationStatus` | `fermenting`, `done` |
| `RequisitionTriggerType` | `lowStockAlert` → `low_stock_alert`, `urgentRequest` → `urgent_request`, `leanSeasonStockpile` → `lean_season_stockpile`, `weeklySchedule` → `weekly_schedule` |
| `RequisitionStatus` | `draft`, `submitted`, `approved`, `denied`, `cancelled`, `purchased`, `reconciled` |
| `ReviewDecision` | `approved`, `denied` |
| `AssignmentStatus` | `assigned`, `issued`, `reconciled` |
| `SupplierGrade` | `a` → `A`, `b` → `B`, `c` → `C`, `d` → `D` |
| `ForecastSource` | `calculated`, `manual` |
| `SeasonType` | `peak`, `normal`, `lean` |
| `StockpileAlertStatus` | `active`, `acknowledged`, `resolved` |

The widget-only `StatusType` has `optimal`, `attention`, `alert`, `neutral` and `accent`. It controls badge styling. [Status badge](lib/core/widgets/status_badge.dart)

### Entity relationships

Solid lines show document nesting. Dashed lines show logical references, including the shared forecast/alert key. The diagram describes the model contract. Firestore does not enforce foreign keys. A harvest record's month groups observations for forecasting without requiring a forecast document.

```mermaid
erDiagram
    AppUser ||..o{ UsernameEntry : uid
    AppUser ||..o{ AppSetting : updatedBy
    AppUser |o..o{ ActivityLog : userId
    AppUser ||..o{ StockMovement : userId
    AppUser ||..o{ FermentationBatch : userId
    InventoryItem ||..o{ StockMovement : itemId
    StockMovement |o..o{ FermentationBatch : stockMovementId
    AssignmentReceipt |o..o{ StockMovement : receiptPath
    AppUser ||..o{ Requisition : preparedBy
    Requisition ||--o{ RequisitionItem : contains
    Requisition ||--o{ RequisitionReview : contains
    Requisition ||--o{ RequisitionAssignment : contains
    RequisitionAssignment ||--o{ AssignmentReceipt : contains
    InventoryItem ||..o{ RequisitionItem : itemId
    InventoryItem ||..o{ AssignmentReceipt : itemId
    AppUser ||..o{ RequisitionReview : recordedBy
    Requisition ||..o{ Scan : requisitionId
    RequisitionReview ||..o{ Scan : "reviewId and scanIds"
    Consolidator ||..o{ RequisitionAssignment : consolidatorId
    Supplier ||..o{ RequisitionAssignment : supplierId
    AppUser |o..o{ RequisitionAssignment : issuedRecordedBy
    AppUser |o..o{ RequisitionAssignment : reconciledRecordedBy
    Supplier ||..o{ Inspection : supplierId
    AppUser ||..o{ Inspection : inspectedBy
    AssignmentReceipt |o..o{ Inspection : receiptPath
    Supplier |o..o{ HarvestRecord : supplierId
    AppUser ||..o{ HarvestRecord : recordedBy
    AppUser |o..o{ Forecast : adjustedBy
    Forecast ||..o| StockpileAlert : forecastId
    AppUser |o..o{ StockpileAlert : acknowledgedBy
    Requisition |o..o{ StockpileAlert : requisitionId
```

## 5. Repositories

Each repository accepts a `FirebaseFirestore` instance and exposes typed collection references via `withConverter`. All six currently provide read methods only. A document getter returns `Future<Model?>`. A single-document watcher returns `Stream<Model?>`. List watchers return `Stream<List<Model>>` and call `limit(limit)`.

| Repository | Collection references | Read methods, grouped in collection order | Default list limit |
|---|---|---|---|
| [UsersRepository](lib/data/users_repository.dart) | `users`, `usernames`, `settings`, `activityLogs` | `getUser`, `watchUser`, `watchUsers`<br>`getUsername`, `watchUsername`<br>`getSetting`, `watchSettings`<br>`getActivityLog`, `watchActivityLogs` | 50 |
| [InventoryRepository](lib/data/inventory_repository.dart) | `inventoryItems`, `stockMovements`, `fermentationBatches` | `getInventoryItem`, `watchInventoryItems`<br>`getStockMovement`, `watchStockMovements`<br>`getFermentationBatch`, `watchFermentationBatches` | 50 |
| [RequisitionsRepository](lib/data/requisitions_repository.dart) | `requisitions`, `items`, `reviews`, `assignments`, `receipts`, `scans` | `getRequisition`, `watchRequisition`, `watchRequisitions`<br>`getItem`, `watchItems`<br>`getReview`, `watchReviews`<br>`getAssignment`, `watchAssignments`<br>`getReceipt`, `watchReceipts`<br>`getScan`, `watchScan` | 50 |
| [SuppliersRepository](lib/data/suppliers_repository.dart) | `suppliers`, `consolidators` | `getSupplier`, `watchSuppliers`<br>`getConsolidator`, `watchConsolidators` | 50 |
| [QualityRepository](lib/data/quality_repository.dart) | `inspections` | `getInspection`, `watchInspections` | 50 |
| [ForecastingRepository](lib/data/forecasting_repository.dart) | `harvestRecords`, `forecasts`, `stockpileAlerts` | `getHarvestRecord`, `watchHarvestRecords`<br>`getForecast`, `watchForecasts`<br>`getStockpileAlert`, `watchStockpileAlerts` | 50 |

Pass the requisition ID to item, review and assignment methods. Receipt methods also take the assignment ID. The `items(...)`, `reviews(...)`, `assignments(...)` and `receipts(...)` reference builders preserve that ancestry. Username and scan methods access individual documents. Listing requisitions or reviews does not fetch scan payloads.

**Write ownership.** The app currently writes to zero collections. The client design calls for admin-managed users, username lookups and settings, staff-created activity logs, and offline client workflows for the operational collections. The rules below describe the permissions available today. **TODO** — specify the writer and permitted operations for each workflow, including who initializes reference data and when forecasts and alerts are generated. There is no backend writer or Cloud Functions deployment.

## 6. Firestore setup

The checked-in Firebase CLI config points to project `tablea-ops`, database `(default)`, region `asia-southeast1`. Firestore is schemaless. A collection appears when its first document is written, including at a nested path. Constructing a typed reference or launching the app creates no data. The index manifest declares zero composite indexes and zero field overrides. [Project config](firebase.json) · [Indexes](firestore.indexes.json) · [Firestore data model](https://firebase.google.com/docs/firestore/data-model)

### Security rules in this checkout

The rules get the signed-in caller's role from `users/{request.auth.uid}.role`. Staff means either `admin` or `procurement_officer`. This table describes the local rules file. Deployment state is unverified. [Firestore rules](firestore.rules)

| Path | Allowed reads | Allowed writes |
|---|---|---|
| `users/{uid}`, `settings/{key}` | Staff get and list | Admin create, update and delete |
| `usernames/{username}` | Anyone may get an exact username. List queries are denied for every role. | Admin create, update and delete |
| `activityLogs/{id}` | Staff get and list | Staff create only. Entries are append-only. |
| All other top-level collections and their descendants | Staff get and list | Staff create, update and delete, including nested requisition records and scans |

The recursive rule excludes all four protected collection names and their descendants. **TODO** — define collection-specific permissions and validation for the operational data, including field types and units, caller attribution, requisition transitions, scan limits and consistency between stock movements and balance changes. Add emulator tests for those rules.

**Seed data and emulators.** There is no seed script, fixture import, Emulator Suite configuration or client emulator connection. The design calls for `suppliers/walkin` with `isRegular: false` and five setting defaults (coverage `0.80`, horizon `3` months and grade A/B/C limits `0.05`, `0.10`, `0.15`). These values are planned seed data. **TODO** — document a repeatable seed and first-admin bootstrap, along with emulator startup and connection steps once implemented. The admin write rule requires an existing admin role document.

## 7. Getting started

Install Git, Flutter with the Dart SDK above, and an Android toolchain and device or emulator. Run from the project root after cloning the configured origin.

```sh
git clone --branch manage_inventory_v3 https://github.com/anderys-dotcom/cacao_app_proj.git
cd cacao_app_proj
flutter doctor
flutter pub get
flutter devices
```

This README describes the working tree on `manage_inventory_v3`. At verification time the model and repository directories were local additions. **TODO** — publish those sources with this README so a fresh clone includes the documented data layer.

The existing Android files target `com.example.cacao_app_prototype` in `tablea-ops`. A checkout containing both files can use them directly. Android is the only platform initialized in `main()`. The other platform runners have no generated Firebase options. [Android configuration](android/app/google-services.json) · [Dart options](lib/firebase_options.dart)

If regenerating the Android configuration, install the Firebase CLI, sign in with access to the project, and run the FlutterFire CLI from the project root. Select the existing Android app if prompted. [Firebase for Flutter setup](https://firebase.google.com/docs/flutter/setup)

```sh
firebase login
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --project=tablea-ops --platforms=android
```

Use the Android device ID from `flutter devices` in the run command.

```sh
flutter run -d <android-device-id>
```

Run the project checks with the following commands.

```sh
flutter analyze
flutter test
```

Verified **9 December 2026** with Flutter 3.50.0. Analysis exited 0 with **No issues found**. The default widget suite passed **1/1**, and the separate data-layer checks reproduced below passed **20/20**.

## 8. Testing

| Suite | Coverage | How to run |
|---|---|---|
| Checked-in widget test | Pumps `CacaoApp`, advances 3.5 seconds and finds “CACAO MONITORING” and “Log in”. It exercises the UI without calling `main()`. | `flutter test` or `flutter test test/widget_test.dart` |
| 19 model checks | One fake document per model. Verifies the document key and exact serialized map, with populated fields and a second all-null optional-field case where applicable. Includes timestamps, enum wire values, centavos, grams and the alert snapshot. | Use the local reproduction below. |
| One repository path check | With Firebase Core mocked, constructs all 19 typed collection references and verifies their paths, including nested receipts and top-level scans. | Included in the same local reproduction. |

The original 20 checks passed using a temporary test file. The equivalent reproduction below runs locally without Firebase credentials or a database. Its results cover conversion and paths. Live reads, rules, offline synchronization and business workflows need separate tests. **TODO** — promote the data-layer checks to a maintained suite under `test/` so default test discovery includes them. [Checked-in widget test](test/widget_test.dart)

<details>
<summary>Run the 20 local Firestore checks</summary>

After `flutter pub get`, save the following Dart block as `build/firestore_checks_test.dart` (create `build/` if needed). Run from the project root.

```sh
flutter test --no-pub --reporter expanded build/firestore_checks_test.dart
```

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cacao_app_prototype/data/forecasting_repository.dart';
import 'package:cacao_app_prototype/data/inventory_repository.dart';
import 'package:cacao_app_prototype/data/quality_repository.dart';
import 'package:cacao_app_prototype/data/requisitions_repository.dart';
import 'package:cacao_app_prototype/data/suppliers_repository.dart';
import 'package:cacao_app_prototype/data/users_repository.dart';
import 'package:cacao_app_prototype/models/activity_log.dart';
import 'package:cacao_app_prototype/models/app_setting.dart';
import 'package:cacao_app_prototype/models/app_user.dart';
import 'package:cacao_app_prototype/models/assignment_receipt.dart';
import 'package:cacao_app_prototype/models/consolidator.dart';
import 'package:cacao_app_prototype/models/fermentation_batch.dart';
import 'package:cacao_app_prototype/models/forecast.dart';
import 'package:cacao_app_prototype/models/harvest_record.dart';
import 'package:cacao_app_prototype/models/inspection.dart';
import 'package:cacao_app_prototype/models/inventory_item.dart';
import 'package:cacao_app_prototype/models/requisition.dart';
import 'package:cacao_app_prototype/models/requisition_assignment.dart';
import 'package:cacao_app_prototype/models/requisition_item.dart';
import 'package:cacao_app_prototype/models/requisition_review.dart';
import 'package:cacao_app_prototype/models/scan.dart';
import 'package:cacao_app_prototype/models/stock_movement.dart';
import 'package:cacao_app_prototype/models/stockpile_alert.dart';
import 'package:cacao_app_prototype/models/supplier.dart';
import 'package:cacao_app_prototype/models/username_entry.dart';

class LocalSnapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  LocalSnapshot(this.id, this.fields);
  @override
  final String id;
  final Map<String, dynamic> fields;
  @override
  Map<String, dynamic> data() => fields;
}

void roundTrip<T>(
  FromFirestore<T> read,
  Map<String, dynamic> Function(T) write,
  String Function(T) idOf,
  String docId,
  Map<String, dynamic> fields, [
  Set<String> nullable = const {},
]) {
  test('$T round trip', () {
    for (final data in [
      fields,
      if (nullable.isNotEmpty) {...fields, for (final key in nullable) key: null},
    ]) {
      final model = read(LocalSnapshot(docId, data), null);
      expect(idOf(model), docId);
      expect(write(model), data);
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  final time = Timestamp(1700000000, 123456000);

  roundTrip(AppUser.fromFirestore, (m) => m.toFirestore(),
      (m) => m.uid, 'document-1', {
        'name': 'name-example', 'username': 'username-example', 'email': 'email-example',
        'role': 'procurement_officer', 'createdAt': time,
      });

  roundTrip(UsernameEntry.fromFirestore, (m) => m.toFirestore(),
      (m) => m.username, 'document-1', {
        'email': 'email-example', 'uid': 'uid-example',
      });

  roundTrip(AppSetting.fromFirestore, (m) => m.toFirestore(),
      (m) => m.key.wireValue, 'alert_coverage_threshold', {
        'value': 0.8, 'updatedBy': 'updatedBy-example', 'updatedAt': time,
      });

  roundTrip(ActivityLog.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'userId': 'userId-example', 'action': 'action-example', 'entityType': 'entityType-example',
        'entityId': 'entityId-example', 'oldValues': {'weightG': 104}, 'newValues': {'weightG': 105},
        'description': 'description-example', 'createdAt': time,
      }, {'userId', 'entityId', 'oldValues', 'newValues'});

  roundTrip(InventoryItem.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'name': 'name-example', 'category': 'packaging', 'variant': 'sticker', 'sizeG': 75,
        'unit': 'pcs', 'quantityOnHand': 105, 'reorderLevel': 106,
      }, {'sizeG'});

  roundTrip(StockMovement.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'itemId': 'itemId-example', 'itemName': 'itemName-example', 'userId': 'userId-example',
        'type': 'out', 'quantity': 104, 'reason': 'reason-example',
        'receiptPath': 'receiptPath-example', 'createdAt': time,
      }, {'receiptPath'});

  roundTrip(FermentationBatch.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'userId': 'userId-example', 'wetWeightG': 101, 'startedAt': time, 'durationHours': 103,
        'endsAt': time, 'status': 'done', 'finalWeightG': 106, 'completedAt': time,
        'stockMovementId': 'stockMovementId-example',
      }, {'finalWeightG', 'completedAt', 'stockMovementId'});

  roundTrip(Requisition.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'requisitionNo': 'requisitionNo-example', 'triggerType': 'weekly_schedule',
        'preparedBy': 'preparedBy-example', 'preparedByName': 'preparedByName-example',
        'status': 'reconciled', 'notes': 'notes-example', 'createdAt': time,
      });

  roundTrip(RequisitionItem.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'itemId': 'itemId-example', 'itemName': 'itemName-example', 'quantityRequested': 102,
        'estimatedUnitPrice': 103,
      });

  roundTrip(RequisitionReview.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'decision': 'denied', 'reviewerName': 'reviewerName-example',
        'recordedBy': 'recordedBy-example', 'scanIds': ['scan-1', 'scan-2'],
        'remarks': 'remarks-example', 'decidedAt': time,
      });

  roundTrip(RequisitionAssignment.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'consolidatorId': 'consolidatorId-example', 'consolidatorName': 'consolidatorName-example',
        'supplierId': 'supplierId-example', 'supplierName': 'supplierName-example', 'assignedAt': time,
        'status': 'reconciled', 'amountIssued': 106, 'issuedByName': 'issuedByName-example',
        'issuedRecordedBy': 'issuedRecordedBy-example',
        'acknowledgmentReceiptNo': 'acknowledgmentReceiptNo-example', 'issuedAt': time,
        'amountReturned': 111, 'reconciledByName': 'reconciledByName-example',
        'reconciledRecordedBy': 'reconciledRecordedBy-example', 'reconciledAt': time,
      }, {'amountIssued', 'issuedByName', 'issuedRecordedBy', 'acknowledgmentReceiptNo', 'issuedAt', 'amountReturned', 'reconciledByName', 'reconciledRecordedBy', 'reconciledAt'});

  roundTrip(AssignmentReceipt.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'receiptNo': 'receiptNo-example', 'itemId': 'itemId-example', 'itemName': 'itemName-example',
        'quantity': 103, 'unitPrice': 104,
      });

  roundTrip(Scan.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'requisitionId': 'requisitionId-example', 'reviewId': 'reviewId-example', 'page': 102,
        'mimeType': 'image/jpeg', 'dataBase64': 'Y2FjYW8=', 'createdAt': time,
      });

  roundTrip(Supplier.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'name': 'name-example', 'phone': 'phone-example', 'isRegular': true, 'currentGrade': 'D',
      }, {'phone', 'currentGrade'});

  roundTrip(Consolidator.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'name': 'name-example', 'phone': 'phone-example', 'isActive': true,
      }, {'phone'});

  roundTrip(Inspection.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'supplierId': 'supplierId-example', 'supplierName': 'supplierName-example',
        'receiptPath': 'receiptPath-example', 'inspectedBy': 'inspectedBy-example',
        'totalWeightG': 104, 'defectiveWeightG': 105, 'grade': 'D', 'inspectedAt': time,
      }, {'receiptPath'});

  roundTrip(HarvestRecord.fromFirestore, (m) => m.toFirestore(),
      (m) => m.id, 'document-1', {
        'supplierId': 'supplierId-example', 'periodMonth': '2026-12', 'weightG': 102,
        'recordedBy': 'recordedBy-example', 'recordedAt': time,
      }, {'supplierId'});

  roundTrip(Forecast.fromFirestore, (m) => m.toFirestore(),
      (m) => m.periodMonth, '2026-12', {
        'calculatedSupplyG': 100, 'predictedSupplyG': 101, 'source': 'manual',
        'adjustedBy': 'adjustedBy-example', 'adjustmentNote': 'adjustmentNote-example',
        'expectedDemandG': 105, 'seasonType': 'lean', 'generatedAt': time, 'actualSupplyG': 108,
      }, {'calculatedSupplyG', 'adjustedBy', 'adjustmentNote', 'actualSupplyG'});

  roundTrip(StockpileAlert.fromFirestore, (m) => m.toFirestore(),
      (m) => m.forecastId, '2026-12', {
        'message': 'message-example', 'shortfallG': 101, 'status': 'resolved', 'createdAt': time,
        'acknowledgedBy': 'acknowledgedBy-example', 'acknowledgedAt': time,
        'requisitionId': 'requisitionId-example',
      }, {'acknowledgedBy', 'acknowledgedAt', 'requisitionId'});

  test('All 19 typed collection paths', () async {
    await Firebase.initializeApp();
    final db = FirebaseFirestore.instance;
    final users = UsersRepository(db);
    final stock = InventoryRepository(db);
    final req = RequisitionsRepository(db);
    final partners = SuppliersRepository(db);
    final quality = QualityRepository(db);
    final outlook = ForecastingRepository(db);
    const parent = 'requisitions/req';
    expect(users.users.path, 'users');
    expect(users.usernames.path, 'usernames');
    expect(users.settings.path, 'settings');
    expect(users.activityLogs.path, 'activityLogs');
    expect(stock.inventoryItems.path, 'inventoryItems');
    expect(stock.stockMovements.path, 'stockMovements');
    expect(stock.fermentationBatches.path, 'fermentationBatches');
    expect(req.requisitions.path, 'requisitions');
    expect(req.items('req').path, '$parent/items');
    expect(req.reviews('req').path, '$parent/reviews');
    expect(req.assignments('req').path, '$parent/assignments');
    expect(req.receipts('req', 'assignment').path, '$parent/assignments/assignment/receipts');
    expect(req.scans.path, 'scans');
    expect(partners.suppliers.path, 'suppliers');
    expect(partners.consolidators.path, 'consolidators');
    expect(quality.inspections.path, 'inspections');
    expect(outlook.harvestRecords.path, 'harvestRecords');
    expect(outlook.forecasts.path, 'forecasts');
    expect(outlook.stockpileAlerts.path, 'stockpileAlerts');
  });
}
```

</details>

## 9. Roadmap / next steps

These are planned client features under the Spark-only constraint. Cloud Functions has no implementation or planned role.

1. **Staff access and data binding.** Connect login to Firebase Auth, load the staff role and provide the repositories to screens via Riverpod. Add loading, empty and error states.
2. **Stock and fermentation.** Build inventory views and write methods. Record each movement and its corresponding `FieldValue.increment()` on the item in one `WriteBatch`. Capture actual final weight at fermentation completion and use a local timer notification.
3. **Purchasing.** Implement draft, submission, approved/denied review with scan evidence for approval, assignments, cash issuance, receipt lines and reconciliation. Keep review scans compressed to the planned 400 KB limit.
4. **Supplier quality.** Persist inspections and recompute the supplier's cached grade in the same batch using the pooled defect rate from the latest five inspections and configured thresholds.
5. **Forecasting and alerts.** Aggregate harvest history by month, preserve manual supply overrides, and create at most one alert per month for low coverage or a lean season. Save the shortfall at firing time.
6. **Rules and verification.** Complete the write policies, seed/bootstrap process and tests described in §§5–8.

## 10. Conventions

| Topic | Project convention |
|---|---|
| Names and keys | Dart files use `snake_case`, classes use `UpperCamelCase`, document fields and collection names use `lowerCamelCase`. Preserve exact wire strings and case, including supplier grades and setting keys. |
| Serialization | Use `fromFirestore(snapshot, [options])` and `toFirestore()`. There are no `fromMap` or `toMap` APIs. IDs come from the document path. Nullable fields are included as null on serialization. |
| Reads and pagination | Pass a named `limit` to override the default of 50 for list watchers. This returns one limited result set. Cursor pagination is unimplemented. Names sort ascending, dated activity and operational lists generally sort newest first, and forecasts sort by descending document ID. Settings, requisition items and receipts have no explicit sort. |
| Errors | A successful single-document read returns null for a missing document. Repositories propagate SDK and conversion errors through the future or stream. Unknown enum strings raise `FormatException`. Missing or wrongly typed required fields fail strict casts. |
| Offline writes (planned) | Use field-specific `update()` for existing documents. Use a single batch for coupled stock writes. Writes that must work offline cannot depend on a Firestore transaction. |
| Identity and secrets | Firebase Auth owns passwords. Keep passwords, PINs and credential hashes out of Firestore, including audit maps. The only user roles are `admin` and `procurement_officer`. |
