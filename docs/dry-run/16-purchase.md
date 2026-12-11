# Feature: Receipts, purchase evidence, supplier notice

**What it does:** Receipts, purchase evidence, supplier notice in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/presentation/requisition_purchasing_screen.dart`.

## Prerequisites
- First complete [13-assignment.md](13-assignment.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Receipt RC-2601-041, 12.5 kg dried beans at ₱135/kg, fictional supplier Amihan.
- Edge cases: Try a second line sharing the same paper receipt number.
- Invalid data: Negative price, zero quantity, or unsupported photo input is rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}/assignments/{id}/receipts; purchaseEvidence; supplierNotices` in the Firebase console or emulator UI.
2. Open assigned purchase; enter receipt RC-2601-041 for 12.5 kg at ₱135/kg and attach disposable receipt photo.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Receipt and evidence documents link to the assignment; invalid amounts are rejected.
- Firebase or local state affected: `requisitions/{id}/assignments/{id}/receipts; purchaseEvidence; supplierNotices`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
