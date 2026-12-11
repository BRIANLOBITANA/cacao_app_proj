# Feature: Draft, triggers, numbering, submission

**What it does:** Draft, triggers, numbering, submission in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/presentation/requisition_form_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Fictional request for 12.5 kg dried cacao beans at ₱135/kg; source is low stock.
- Edge cases: Try 0.001 kg, 12.5 kg, a 121-character note, and a Unicode note.
- Invalid data: Zero or negative quantity and empty required fields must be rejected before submission.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}; requisitions/{id}/items; deviceCodes` in the Firebase console or emulator UI.
2. As officer open Requisitions → New; select low stock, add Dried cacao beans at 12.5 kg, save a draft, then submit.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- A numbered requisition and item document are created; invalid quantities are rejected.
- Firebase or local state affected: `requisitions/{id}; requisitions/{id}/items; deviceCodes`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
