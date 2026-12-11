# Feature: Manager review and signed approval

**What it does:** Manager review and signed approval in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/presentation/requisition_review_screen.dart`.

## Prerequisites
- First complete [10-requisition.md](10-requisition.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing admin UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Submitted officer request; admin reviewer; disposable fictional signed JPEG.
- Edge cases: Try return reason “Need supplier quote — Niño Farm”.
- Invalid data: Same person as preparer, missing signed JPEG, or blank return reason is rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `requisitions/{id}; requisitions/{id}/reviews; scans` in the Firebase console or emulator UI.
2. As admin open submitted request; approve with a fictional signed JPEG; repeat with Return and a reason.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Review record and scan evidence are linked; self-review and missing signatures are rejected.
- Firebase or local state affected: `requisitions/{id}; requisitions/{id}/reviews; scans`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
