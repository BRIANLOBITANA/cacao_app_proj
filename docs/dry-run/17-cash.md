# Feature: Cash reconciliation and override

**What it does:** Cash reconciliation and override in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/dry_payment.dart; lib/features/requisitions/presentation/requisition_assignment_screen.dart`.

## Prerequisites
- First complete [16-purchase.md](16-purchase.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: ₱5,000 issued, ₱1,687.50 receipts, ₱3,312.50 returned, zero difference.
- Edge cases: Try ₱3,000 returned, leaving ₱312.50 difference.
- Invalid data: Officer cannot authorize a nonzero difference; admin needs a reason.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}/assignments/{id}` in the Firebase console or emulator UI.
2. Enter returned cash so issued minus receipts minus returned equals zero; then try a nonzero difference as officer.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Zero reconciles; only manager or admin can authorize a difference with a reason.
- Firebase or local state affected: `requisitions/{id}/assignments/{id}`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
