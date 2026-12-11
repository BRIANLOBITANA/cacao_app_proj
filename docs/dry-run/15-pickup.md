# Feature: Pickup quality inspection and evidence

**What it does:** Pickup quality inspection and evidence in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/requisitions/presentation/pickup_inspections_panel.dart`.

## Prerequisites
- First complete [14-quotes.md](14-quotes.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Amihan delivery with 12.5 kg inspected and 0.4 kg defects; disposable signed JPEG.
- Edge cases: Try zero defects and exactly 12.5 kg defects.
- Invalid data: Defects above 12.5 kg or a missing required signature are rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `inspections; inspections/{id}/evidence` in the Firebase console or emulator UI.
2. Open a purchase assignment; record 12.5 kg inspected and 0.4 kg defective; attach a disposable signature image.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Inspection, evidence and activity entry are linked; defective weight above inspected is rejected.
- Firebase or local state affected: `inspections; inspections/{id}/evidence`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
