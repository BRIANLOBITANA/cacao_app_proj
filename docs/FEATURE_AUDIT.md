# Proposed system feature audit

This checklist covers the text and all eight diagrams in `Proposed_System.docx`. Status describes the code before this audit. “Partial” includes a workflow whose app record does not establish every step in the proposal. The last column records the result of this work. Feature IDs link to `TEST_DATA.md`.

| ID | Feature or process and expected behavior | Initial status | Code evidence | Result |
| --- | --- | --- | --- | --- |
| F01 | Requisition triggers and filing. A procurement officer files low-stock, urgent, lean-season, or weekly requests. | Implemented | `lib/models/firestore_enums.dart`, `lib/features/requisitions/presentation/requisition_form_screen.dart` | Verified |
| F02 | Form output and manager decision. Print or save PDF, record approval with a signed scan, or return a denial for revision or cancellation. | Implemented | `lib/features/requisitions/requisition_pdf.dart`, `lib/data/requisitions_repository.dart`, `lib/features/requisitions/presentation/requisition_review_screen.dart` | Verified |
| F03 | Assignment, cash advance, acknowledgment, and reconciliation. Record consolidator, advance, receipt lines, returned change, and cashier reconciliation. | Partial | `lib/data/requisitions_repository.dart`, `lib/features/requisitions/presentation/requisition_assignment_screen.dart` | Existing recorded flow retained; physical signature remains unresolved |
| F04 | Wet purchase. Weigh good and defective pods, reclassify hidden defects, weigh extracted beans, pay by bean weight, retain both parties’ records, and update farmer defect rate. | Partial | `lib/features/requisitions/presentation/wet_pickup_inspections_panel.dart`, `lib/models/wet_pickup_inspection.dart`, `lib/data/requisitions_repository.dart` | Wet pickup QA records the pod and bean weights, updates the farmer’s pooled grade, and logs the inspection. Extracted-weight payment and supplier confirmation are future work. |
| F05 | Dried purchase. Select approved seller, agree a quote, inspect at pickup, replace defects or buy accepted weight, update seller history, and retain receipt. | Partial | `lib/features/requisitions/presentation/pickup_inspections_panel.dart`, `lib/features/requisitions/dry_payment.dart`, `lib/data/requisitions_repository.dart` | Dried-bean receipts use verified accepted weight at the agreed price. Fully rejected purchases close without payment and reconcile the cash advance. Receipt scans remain open. |
| F06 | Wet receiving. Compare purchased and delivered weight, report difference, capture supplier, time, weight, and fermentation box. | Partial | `lib/data/inventory_repository.dart` `startBatch`, `lib/features/inventory/presentation/inventory_screen.dart` `StartBatchScreen` | Receipt-linked arrivals save expected weight, signed variance, and discrepancy status; staff can resolve open discrepancies |
| F07 | Dried receiving. Compare weight, report discrepancy, then capture supplier, date, quantity, and storage rack. | Missing | `lib/data/requisitions_repository.dart` `reconcile` posts aggregate stock | Receipt-linked arrivals store rack, supplier, signed variance, and a lot linked to the stock movement. New dry purchasing remains open |
| F08 | Fermentation completion. Notify staff and transfer completed beans to the separate fermented rack. | Partial | `lib/features/inventory/fermentation_notifications.dart`, `lib/data/inventory_repository.dart` `completeBatch` | Completion requires a rack and stores it with the existing stock transfer |
| F09 | Inventory catalog. Track dried, fermenting wet, and fermented beans, four tablea products, two pouch sizes, and four sticker variants. | Partial | `lib/models/inventory_item.dart`, `lib/models/firestore_enums.dart`, `lib/features/inventory/presentation/inventory_screen.dart` | Sized catalog entries and sticker product identity are now supported; a provisioned catalog is still required |
| F10 | Production and packaging. Post finished tablea and deduct beans, correctly sized pouches, and matching stickers. | Partial | `lib/data/inventory_repository.dart` `recordProductionRun`, `lib/features/inventory/product_match.dart` | Sized product matching and one-to-one packaging checks added |
| F11 | Low-stock alert and requisition. Alert when beans, pouches, or stickers reach reorder level and permit a new request. | Partial | `lib/data/inventory_repository.dart` `recordMovement`, `lib/features/requisitions/presentation/requisition_form_screen.dart` | Production now creates low-stock alerts; an officer can open a draft preselected to the alerted item |
| F12 | FIFO. Allocate each stock withdrawal against the oldest available receipt first. | Missing | `lib/models/stock_movement.dart`, `lib/data/inventory_repository.dart` | Needs lot-level data and migration decision |
| F13 | Monthly count. Count every item, investigate gaps, adjust stock, and close the month. | Partial | `lib/data/inventory_repository.dart` `reconcileCount`, `lib/models/stock_count.dart`, `lib/features/inventory/presentation/inventory_workflows_screen.dart` | Investigation notes and a current-month checklist added; completion is shown when every current catalog item has a count |
| U01 | Staff login, roles, and profile. Authenticate staff and manage their profile. | Undocumented | `lib/core/staff_session.dart`, `lib/features/profile/presentation/profile_screen.dart` | Documented |
| U02 | Alerts inbox and preferences. View, filter, mark read, and configure warnings. | Undocumented | `lib/features/alerts/presentation/alerts_screen.dart`, `lib/features/profile/presentation/profile_screen.dart` | Documented |
| U03 | Activity history. Display operational audit events. | Undocumented | `lib/data/activity_log_service.dart`, `lib/features/activity/presentation/activity_screen.dart` | Documented |
| U04 | Supplier contacts and quality grading. Maintain contacts, record inspections, and recompute grade. | Undocumented | `lib/features/suppliers/presentation/supplier_contacts.dart`, `lib/data/quality_repository.dart` | Documented |
| U05 | Harvest history and forecast. Record monthly harvest, calculate supply, override a prediction, and raise stockpile alerts. | Undocumented | `lib/data/forecasting_repository.dart`, `lib/features/forecast/presentation/forecast_screen.dart` | Documented |
| U06 | Inventory scan and reports. Open an item from its code and view stock and movement reports. | Undocumented | `lib/features/inventory/presentation/inventory_screen.dart` `ScanScreen`, `ReportsScreen` | Documented |
| U07 | Manual stock movement and reversal. Post incoming or outgoing stock and undo permitted entries. | Undocumented | `lib/data/inventory_repository.dart` `recordMovement`, `reverseMovement` | Documented |
| U08 | Drying run. Move fermented beans through a drying run and post dried output. | Undocumented | `lib/data/inventory_repository.dart` `startDryingRun`, `completeDryingRun` | Documented |
| U09 | Example records. Review and apply a guarded replacement of seeded records. | Undocumented | `tool/replace_demo_with_examples.mjs` | Documented |
| U10 | Process-entry and telemetry prototypes. Standalone screens contain local or sample data. | Undocumented | `lib/features/process/presentation/process_screen.dart`, `lib/features/monitoring/presentation/monitoring_screen.dart` | Documented as prototypes |

## Needs clarification

- **Signed wet-purchase acknowledgment and shared records.** Specify the accepted signature evidence and how a supplier without a staff account receives or confirms the three weights.
- **Approved sellers.** Admins now grant approval. Existing suppliers start unapproved until reviewed. Approval still needs to gate the new dry purchasing workflow.
- **Legacy stock posting.** New deliveries post stock from receiving. Historical purchases already credited by the legacy movement ID are kept out of the queue.
- **FIFO migration.** Existing stock has only aggregate balances and may lack dated source lots. Specify how opening balances should be dated and allocated.
- **Reorder equality.** Prose says “reach” the point, Figure 6 says “below.” Existing code treats equality as low stock. This behavior is retained.

## Staff account administration

The app has no admin workflow for creating a Firebase Authentication user. Firestore rules allow an admin to create the matching `users/{uid}` profile and `usernames/{username}` lookup. A separate authenticated provisioning action created the requested live procurement-officer example account and both records. A live sign-in and staff-profile read succeeded. Building an in-app account creation workflow would require an explicit account-provisioning design, including role assignment and recovery if profile creation fails after Authentication succeeds.

Advance text to regular suppliers was removed from scope at the user's request. The proposal mentions it, and no app implementation or test cases are expected.

## Changes and verification

Sized finished products now carry 75 g or 120 g catalog sizes, and stickers identify the regular or fermented product they fit. The production path checks matching materials and one pouch and sticker per finished piece while retaining historical unsized catalog records. Production writes low-stock alerts, and an officer can open a requisition draft preselected to the alerted item. Physical-count differences require an investigation note. A current-month checklist shows every catalog item and completion when each has a count. These changes involve `lib/models/inventory_item.dart`, `lib/models/stock_count.dart`, `lib/data/inventory_repository.dart`, the inventory, alerts, and requisition screens, `lib/features/inventory/product_match.dart`, and `firestore.rules`.

Verification completed with 111 Flutter unit and widget tests, 14 focused Auth and Firestore emulator tests, two inventory seed tests, one requisition seed test, six forecast rules tests, one Android inventory integration test, and one Android requisition integration test. `flutter analyze --no-pub` and `git diff --check` passed. The seed suites were run separately because the inventory seed asserts a fixed demonstration-record count and the requisition seed adds its own demonstration inventory.

The updated Firestore rules have been tested locally. They have not been published to the live project. The live account was created and its sign-in, profile read, and username lookup were verified separately.

## Flowchart implementation checkpoint

- **Receiving** (F06–F08): new bean arrivals use the outstanding receipt weight before the delivery as their comparison weight. Wet excess of 1 g counts as a match; dry variances are recorded to the gram. A discrepancy can be resolved by staff from Receiving. Dried storage lots are visible under Inventory → History. Older records without variance or rack data remain readable.
- **Supplier foundations** (F04/F05): admins can approve or revoke a seller in Supplier contacts. Standalone inspections save their own defect rate and update the supplier’s pooled grade, rate, sample count, and inspection date. Purchase-linked QA remains open.
- **Still needed**: requisition trigger automation, purchase-linked wet and dry QA and pricing, acknowledgments and supplier notification, backfills, and device rollout.
- **Compatibility**: new wet/dry arrivals, rack completion, and inspection writes require the upgraded client when these rules are deployed. Coordinate the app and rules release. No historical locations are fabricated.

## Requisition approval and cash controls

- A manager or admin records approval, returns a submission to draft, or cancels it. The preparer cannot approve their own submission. Returns and cancellations retain the reason and reviewer in a review round.
- Purchasing completion requires an issued assignment with a real receipt. Cash issuance and receipt saves create activity entries atomically. Staff can save up to three receipt lines in one action and add another set afterward.
- Reconciliation uses the persisted receipt prices and quantities in centavos. A nonzero difference requires a manager or admin to reconcile with a reason. The assignment retains the signed difference, authorizing user ID, and reason.
- Existing reviews and reconciled assignments remain readable. In-flight legacy assignments without a receipt total can be verified against up to five existing receipt IDs. Larger legacy lists or documents without a receipt manifest require a trusted migration before editing receipts or reconciling. The new rules require the matching app version for cash and review writes.
- Provision manager profiles through the existing administrator-managed staff setup by setting the Firestore role to `manager`. Cashiers remain named directory entries in this phase. No live accounts were changed.

## Dried-bean supplier quotes

- Add a dried cacao catalog item to a requisition as a kilogram line. An approved requisition can have separate dry assignments and wet or other assignments.
- Start dry assignments with an approved seller. Record requests from approved alternative sellers, decline with a reason, or agree the final quantity and unit price with a signed quote reference.
- Selecting the quote records its seller, grams, and centavos per kilogram on the assignment. Cash issuance requires that agreement and current seller approval.
- Save one linked dried-bean receipt per agreed quote. The form starts at the agreed weight and uses the agreed price. The purchased weight may be lower than the agreed weight. Older receipts remain readable and can follow the existing receiving workflow.
- Staff enter a reference to the signed quote. The signed document stays with the purchase paperwork. Purchase-linked QA, accepted-weight payment, and supplier notifications remain open.
