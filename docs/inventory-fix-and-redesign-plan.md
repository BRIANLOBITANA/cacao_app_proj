# Inventory fix and redesign: findings and delivery plan

## Verified findings

- The phone reported `PERMISSION_DENIED` for the fermentation save and for a read of `alerts/batch_due_box2_{uid}`. The emulator reproduced both failures. An atomic completion of the existing `EX-box2` record fails against the deployed and local rules; changing its invalid example code to a valid `FB-YYMMDD-A1` code makes the same local save pass. An isolated `activityLogs` create passes. The production rules are older than the checked-in rules.
- The due-alert read fails because `resource.data.userId` is accessed before the alert exists. The read rule must authorize a nonexistent deterministic alert ID without widening access to other users' alerts.
- `tool/reset_with_examples.mjs` created `EX-box1`, `EX-box2`, and `EX-box3`. Live records `fermentationBatches/box1`, `/box2`, and `/box3` have those codes but no `isDemo` marker. They are listed here and must not be deleted automatically. Their linked receiving and alert references must be reviewed in a manifest before any targeted cleanup.
- The live officer user documents store `role: "procurement_officer"`, exactly matching the current field, spelling, and capitalization. Administrator access is also required.
- Existing rules cover `inventoryItems`, `stockMovements`, `stockCounts`, `fermentationBatches`, `dryingRuns`, `productionRuns`, `activityLogs`, and `alerts`. Nested Requisition/Purchasing/Receiving, scans, settings, users, and Supplier Quality dependencies also need regression checks. `stockMovements` must stay create-only.
- The current fermentation completion directly increases available fermented bean stock; drying independently converts fermented stock to dried stock. This does not implement the requested wet-bean stage order. `ProductionRun` is currently a one-step completed record, with no in-progress state. `DryingRun` has no due date, rack, or rain extension. There is no reliable lot cost ledger.
- The existing report screen shows counts only. It does not generate files. The existing app uses `pdf` and `printing`; `flutter analyze` passes, as do 131 Flutter tests and 16 existing emulator rules tests at baseline.

## Inventory save and submit audit

| Action | Current entry point | Required result |
| --- | --- | --- |
| Move beans from fermentation | `CompleteBatchScreen` / `completeBatch` | Atomic fermenting-to-drying transition, measured weight, visible outcome |
| Move beans from drying | `CompleteDryingScreen` / `completeDryingRun` | Atomic drying-to-rack transition, measured weight, visible outcome |
| Start/finish production run | `ProductionRunsScreen` / `recordProductionRun` | Two-step run lifecycle, FIFO allocation, packaging preview, visible outcome |
| Take out / stock in | `MovementScreen` / `recordMovement` | One movement, balance update, visible outcome |
| Count submit | `CountScreen` / `reconcileCount` | Count and correction atomically, visible outcome |
| Correction / reversal | `MovementHistoryScreen` / `reverseMovement` | Compensating movement, visible outcome |
| Alert actions | `InventoryHomeView` / `AlertsRepository` | Mark/delete with failure feedback and restored card on error |
| Export | `ReportsScreen` | PDF/XLSX generation and share sheet, visible outcome |
| Item and reorder settings | `AddItemScreen`, `ReorderScreen` | Single submit, timeout, visible outcome |
| Wet-bean receiving | `ReceivingScreen` / `recordReceiving` | Box occupancy picker and atomic receiving/batch record |

## Phased implementation

1. Repair rules, stage order, error handling, names, seed path, and targeted emulator tests. Preserve other feature permissions; add only needed indexes. Never auto-delete unmarked live records.
2. Build three typed report datasets and generate PDF/XLSX files with native sharing, pagination, cost provenance, and report tests.
3. Add palette tokens, original category icon, and the reusable Inventory components.
4. Rebuild Summary with Manila-time greeting, Today tasks, tiles, sections, refresh, and loading states.
5. Rebuild In progress and source-bound movement flows; use Boxes 1–2 and Sun Drying Racks 1–2 with occupancy validation.
6. Implement Beans → Amount → Review, in-progress production runs, finish preview, FT/TB numbers, and atomic finish.
7. Add only the stock trend and weight-stage charts, with item and run details.
8. Polish Alerts, History, motion, dark variants, small-phone layout, and reduced motion.

## Verification and rollout

Every phase must pass focused tests before the next. Final gates are `flutter analyze`, `flutter test`, and `firebase emulators:exec --only auth,firestore --project demo-cacao-req "node --test test/rules/*.test.mjs"`. Release tested rules and required indexes before enabling the new client workflow. Deploy rules with `firebase deploy --only firestore:rules`.

## Implementation status

The first rules repair is implemented locally. Missing deterministic due-alert reads now work for the owner and remain denied to other users. Legacy `EX-box1`–`EX-box3` codes are accepted only for already-present records; new fermentation records still require an `FB` code. `stockMovements` has no client delete permission. Emulator tests cover the missing alert and a legacy completion. The example reset path no longer creates `EX-box` records or the linked example due alert. Live unmarked example records were not deleted.

The fermentation action logs its underlying error, stops after a bounded wait, retains the entered weight on failure, and gives plain feedback. Due-alert synchronization logs failures, and alert acknowledgement keeps its card visible on failure. Location/supplier headings replace internal codes on the main fermentation cards. This work does **not** implement the new wet-bean stage model yet. The existing service still finishes fermentation directly into available fermented stock, so the button is labeled “Complete fermentation” until a real drying transfer exists. The report screen, production lifecycle, remaining save audit, and visual redesign also remain to be implemented. No new composite index was needed for the reproduced permission failure. These gaps must be closed before treating the full plan as delivered.

## Export phase update

The Inventory overflow now opens an Export reports bottom sheet with Monthly count, Stock summary as of a date, and Receiving discrepancies. Each offers PDF and Excel. Reports load from Firestore with paginated server reads, show progress, time out, log errors, and open the native share sheet. The PDF includes the cooperative name and generated time; monthly counts include a signature line. Excel has a frozen bold header, numeric quantities, widths, and currency formatting. The stock report reconstructs historical quantities from movements and computes FIFO value where a purchase receipt provides the price; unknown opening or non-purchase costs are shown as “Cost unavailable.” This is partial cost coverage until the planned lot ledger is implemented. Report generation tests cover non-empty PDF, Excel header/numeric cell/freeze, and Manila end-of-day handling.

## Design foundation update

Inventory now has a theme extension for the specified cacao palette, including dark variants. Shared components cover stock gauges, status chips, FT/TB tags, three-stage trackers, summary tiles, choice cards, quantity steppers, packaging previews, empty states, skeleton loaders, and a consistent cacao/category/stage icon set. The Summary stock rows now use the gauge and category icon, and summary tiles use the shared tile. Widget tests cover the gauge, tracker, and stepper. The app itself still supplies a light theme; dark palette values are ready for future dark-mode support. Existing Inventory dropdowns and stage/production flows remain for later phases.

## Summary phase update

The Summary tab now opens with a Manila-time greeting and a direct link to Alerts. Today's card derives work from active fermentation and drying records, bean balances, Monday, and count history. It uses a seven-day drying due date until the drying extension fields arrive in phase 5. Tapping a row opens the existing action. Automatic completion follows the underlying records; manual ticks are stored on this device per officer and Manila day. The count reminder treats a current-month count as the remedy for an overdue prior month, without backdating a physical count.

The four tiles now show low stock, FT/TB ready kilograms, fermenting/drying counts, and open alerts. Stock sections have category icons, low badges, gauges, and wet beans in fermentation or drying. Pull to refresh, skeleton loading, and brief count animation are in place. The monthly count UI and query now use Manila month boundaries. At the end of phase 4, `flutter analyze` reported no issues; the full Flutter suite passed (146 tests), and 12 focused Inventory tests passed after the final month-boundary adjustment.

## In progress and wet-bean move phase update

The wet-bean write path now moves an active fermentation record into a linked sun-drying record, with no stock increase at that step. The second measured move adds only the after-drying weight to the Fermented Beans Rack stock item. Firestore rules require the linked fermentation/drying write, reject the old direct-to-stock completion and standalone drying creation, and keep stock movements create-only. Existing drying records remain readable and can be finished through the older conversion path. Rain extensions update the due date with a note and reschedule the local reminder; due drying also creates an owner-scoped Inventory alert when the Inventory screen checks it.

In progress cards show locations, suppliers, wet weights, stage trackers, and one next-step button. Both move screens take their source from the card, set the destination automatically, compare measured weights, and show bounded success or failure feedback. The receiving picker and the Inventory fermentation-start picker show only Fermentation Boxes 1 and 2, including occupancy. Service methods check box and rack occupancy before committing. Legacy `Box 1`/`Box 2` labels map to the same physical locations. These checks can still race if two people save to the same location simultaneously; a Firestore location lock would be needed for strict concurrent occupancy.

Phase 5 verification: `flutter analyze` reported no issues, all 148 Flutter tests passed, and all 16 Firestore emulator rules tests passed. The new rules tests verify the required linked move, reject direct-to-stock and standalone drying writes, verify a rain extension, and keep stock movements immutable. No composite index was needed for the new status queries. The rules remain local until deployed with `firebase deploy --only firestore:rules`.

## Production run phase update

The + menu now opens a Beans → Amount → Review start flow. Fermented FT and dried TB beans have distinct accent colors and rack gauges. Amount chips offer 3 kg, 5 kg, and All. Review shows the proposed run number, selected weight, and allocated source lots, oldest first, with supplier and receipt date where present. Earlier stock without a receipt is labeled as such. Start atomically creates an in-progress run, consumes only the beans, records the movement, and raises a low-stock alert when appropriate. The In progress tab shows the FT/TB run tag, bean type, weight taken, start time, and a Finish button. Existing completed production records remain readable.

Finish has 120 g and 75 g quantity steppers, a live used-weight meter, a processing-loss amount, and a packaging/sticker preview. The app blocks Finish when output weight exceeds beans taken, a matching product is missing, or packaging is short. Saving atomically consumes packaging, adds tablea, updates the run, records movements and audit history, and shows a success screen. Firestore rules enforce the start and finish transitions and product/packaging relationships; the emulator covers both sizes in one finish and rejects wrong stickers and excess output. FIFO is reconstructed from the complete movement history, with an explicit opening-stock lot when older receipts are unavailable. For urgent runs, the optional picker links an existing, active requisition and both service and rules verify it. Concurrent starts can still propose the same daily run number; Firestore rejects the second write and the officer can retry after returning to Review.

Phase 6 verification: the full Flutter suite passed (152 tests), all 16 Firestore emulator rules tests passed, and the targeted Inventory analyzer reported no issues. No package or composite index was added. The next phase is charts, item detail, and lot/run detail.

## Charts and detail phase update

Item detail now opens with the shared large StockGauge, a 30-day stock trend, weekly usage, and remaining FIFO lot rows showing supplier, receipt date, quantity, and storage location. The trend reconstructs Manila end-of-day balances from the live balance and the complete movement history, and marks the reorder point with a dashed line. A receipt linked to a wet-bean lot opens its weight detail. In progress fermentation and drying cards also open that detail, showing the recorded Wet → After fermentation → After drying weights and losses as each measurement becomes available. Production run cards and grouped History entries open run detail with source lots, taken weight, finished-pack weight, and pack counts. Older runs without output weights display an unavailable message instead of a false zero. The only new dependency is `fl_chart`; no Firestore schema, rules, or index change was needed in this phase. Focused tests cover the 30-day derivation, 360dp chart layout, and the older-run case. The full Flutter suite passed with 155 tests before the final older-run display adjustment; its focused widget test passed afterward.

## Alerts, History, and motion polish

The Alerts tab keeps urgency sections, its badge, inline actions, and swipe to Done. Cards now show stage/category icons and a written status alongside color. A drying due alert opens that drying move directly; a fermentation due alert opens its specific fermentation move. History keeps its date headings and filters, adds icons for received, moved, used, taken out, and corrected stock, and shows FT/TB tags on new production runs. Summary and stock detail use visible FT/TB tags beside the corresponding quantities and items. The remaining Add item dropdowns were replaced by large choices; weight or pieces is derived from the category, with 120 g and regular tablea preselected where relevant. No dropdown remains in Inventory.

The + button rotates while its action sheet is open, sheet actions and key cards appear with a brief fade/slide, and reduced-motion settings disable those animations. Loading views now use the shared skeleton and key empty views use the shared illustration/icon state. Cacao accent and status colors resolve for a dark theme; the app itself currently defines only a light theme, so this phase does not enable dark mode across unrelated screens. Tests exercise 320–360dp widths, dark palette rendering, reduced motion, FT/TB History tags, choice layout, and a denied stock save. The older Inventory save forms now use timeouts, plain failure messages, error-code logging, disabled save buttons, retained input, success feedback, and a light haptic. No package, Firestore rule, or index change was needed in this polish phase.

Final local verification: `flutter analyze` reported no issues, all 161 Flutter tests passed, all 16 Firestore emulator rules tests passed, and `git diff --check` reported no whitespace errors. The repaired rules are in the repository but have not been deployed. Deploy them with `firebase deploy --only firestore:rules` after reviewing the live example records listed above.

## Final handoff

The broken fermentation save was an atomic-write rules failure: the old example record used `EX-box2`, which the batch validation rejected. The device named the `activityLogs` write in the failed commit, but an isolated activity-log create passed in the emulator. The missing due-alert read was a separate rules bug: it tried to access `resource.data.userId` before that alert existed. The rules now permit legacy `EX-box1`–`EX-box3` codes only on existing records, allow an owner to probe their missing deterministic due alert, and retain officer/admin role checks. No new composite index was required.

The `EX-box` labels originated in `tool/reset_with_examples.mjs`. The live records `fermentationBatches/box1` (`EX-box1`), `/box2` (`EX-box2`), and `/box3` (`EX-box3`) lack a demo marker, so none was deleted. The reset path no longer creates them, and the officer-facing cards show location and supplier instead of those codes. Review linked receiving and alert records before any targeted live cleanup.

The final wording audit also removed fermentation “batch” wording from Inventory history, reminders, and due notices. Legacy codes are rendered as box labels where a location can be recovered; the underlying stored history text and document IDs were not changed. The small receiving-side linked-record label now shows box and supplier instead of the internal code. When the updated app opens, it refreshes pending local fermentation reminders with the box label or clears an already-due reminder, so old `EX-box` notification titles do not remain scheduled. The added naming test, due-notice test, and complete 161-test Flutter suite passed after this change.

| Screen | Before | After |
| --- | --- | --- |
| Summary | Text-heavy stock lists | Manila greeting, Today checklist, summary tiles, collapsible stock sections, gauges, FT/TB tags |
| In progress | Internal codes and unclear stage actions | Location/supplier cards, stage tracker, direct wet-bean moves, active production runs |
| Move beans | User-selected next type and destination | Source-bound measured moves in fermentation → sun drying → Fermented Beans Rack order |
| Production runs | One-step completion form | Beans → Amount → Review start, FIFO lots, finish preview, two product sizes, success feedback |
| Alerts | Plain cards | Stage/category icons, urgency groups, direct actions, written status, swipe to Done |
| History | Plain movement list | Type icons, FT/TB run tags, retained date headers and filters, run detail link |
| Item and lot detail | Balance and recent text only | Large gauge, 30-day trend, FIFO lots, and recorded weight-stage bars |
| Export reports | No file or share action | Three reports in PDF and Excel, native share sheet, dates, progress, and error feedback |
| Add item and receiving box selection | Dropdown/typed choice | Large choice cards and a box occupancy grid |

Key changed paths: `firestore.rules`, `tool/reset_with_examples.mjs`, `lib/data/inventory_repository.dart`, `lib/data/alerts_repository.dart`, `lib/models/{fermentation_batch,drying_run,production_run}.dart`, `lib/features/inventory/`, `lib/features/receiving/presentation/receiving_screen.dart`, `lib/core/theme/app_theme.dart`, `pubspec.yaml`, `pubspec.lock`, and the related `test/inventory_*.dart`, `test/rules/inventory*.test.mjs`, `test/rules/profile_alerts_activity.test.mjs`, and receiving tests. `firestore.indexes.json` did not change. Packages added were `excel_community`, `share_plus`, and `fl_chart`; `pdf` and `printing` were already present.

Limits: local tests verify PDF/Excel generation but the native share sheet was not checked on a physical phone. Dark palette variants were tested, while the app as a whole still supplies only a light theme. Older drying records retain their former completion route for backward compatibility. Concurrent users can still choose the same free box/rack; without a shared location lock, both occupancy saves may succeed. Concurrent production starts can preview the same daily number; Firestore rejects the second save with visible feedback. Strict reservation would need separate location/counter records. Historical opening stock without a purchase price is marked “Cost unavailable.” The rules have not been deployed to the live Firebase project.
