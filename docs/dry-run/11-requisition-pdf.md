# Feature: Requisition PDF export

**What it does:** Requisition PDF export in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/requisition_pdf.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Submitted fictional requisition with one 12.5 kg dried-bean line and ₱135/kg estimate.
- Edge cases: Try multi-line request and long item name; inspect page breaks.
- Invalid data: Export failure must not change requisition state or create another PDF record.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `No Firestore write` in the Firebase console or emulator UI.
2. Open a submitted requisition; tap print or share PDF.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- The PDF contains the numbered request and line values; a native share or print sheet opens.
- Firebase or local state affected: `No Firestore write`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
