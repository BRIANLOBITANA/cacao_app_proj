# Feature: Purchase assignment and cash advance

**What it does:** Purchase assignment and cash advance in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/presentation/requisition_assignment_screen.dart`.

## Prerequisites
- First complete [12-review.md](12-review.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Approved request; officer assignee; cash desk; advance ₱5,000.
- Edge cases: Try two assignments to the same approved requisition.
- Invalid data: Unknown assignee, missing cashier, and negative advance are rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}/assignments; cashiers` in the Firebase console or emulator UI.
2. Open an approved request; assign an officer and cashier; enter ₱5,000 advance.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Assignment references existing staff and cashier and shows issued cash.
- Firebase or local state affected: `requisitions/{id}/assignments; cashiers`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
