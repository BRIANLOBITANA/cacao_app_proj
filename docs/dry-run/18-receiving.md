# Feature: Physical receiving and discrepancy closure

**What it does:** Physical receiving and discrepancy closure in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/receiving/presentation/receiving_screen.dart`.

## Prerequisites
- First complete [16-purchase.md](16-purchase.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Receipt RC-2601-041 with 12.5 kg expected; 12.0 kg accepted and 0.5 kg shortage.
- Edge cases: Try two arrivals of 6.0 kg each.
- Invalid data: Negative arrival and unexplained excess are rejected; stock must never be credited twice.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}/assignments/{id}/receipts/{id}/receivings; stockMovements` in the Firebase console or emulator UI.
2. Open Receiving; select RC-2601-041; accept 12.0 kg and record 0.5 kg shortage with a reason.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Receiving and stock movement record accepted quantity once; remaining quantity updates.
- Firebase or local state affected: `requisitions/{id}/assignments/{id}/receipts/{id}/receivings; stockMovements`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
