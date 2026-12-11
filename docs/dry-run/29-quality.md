# Feature: Supplier inspection and grade

**What it does:** Supplier inspection and grade in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/suppliers/presentation/new_inspection_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Amihan inspection of 12.5 kg with 0.4 kg defective and fictional notes.
- Edge cases: Try zero defects and the grade threshold at exactly 5%.
- Invalid data: Defective weight above total and a negative weight are rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `inspections; suppliers; activityLogs` in the Firebase console or emulator UI.
2. Open Supplier Quality → Amihan Cacao Farm → New inspection; record 12.5 kg total and 0.4 kg defective.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Inspection, calculated grade, supplier summary and activity log agree.
- Firebase or local state affected: `inspections; suppliers; activityLogs`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
