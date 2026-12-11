# Feature: Tablea start, finish, packaging

**What it does:** Tablea start, finish, packaging in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/inventory/presentation/production_run_screens.dart`.

## Prerequisites
- First complete [24-drying.md](24-drying.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Three kilograms dried beans from FIFO lots; 20 tablea pieces at 120 g each with matching pouches and stickers.
- Edge cases: Try 75 g pieces and a mixed 75/120 g finish.
- Invalid data: Output mass above bean input or insufficient matching packaging is rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `productionRuns; stockMovements; inventoryItems` in the Firebase console or emulator UI.
2. Open Inventory → In progress → Start processing batch; choose 3 kg; review FIFO lots; finish as 120 g pieces.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Run progresses to completed, consumes matching packaging and credits finished pieces.
- Firebase or local state affected: `productionRuns; stockMovements; inventoryItems`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
