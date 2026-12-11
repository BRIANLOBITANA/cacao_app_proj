# Feature: Inventory PDF and Excel reports

**What it does:** Inventory PDF and Excel reports in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/inventory/presentation/inventory_reports_screen.dart; lib/features/inventory/inventory_reports.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Seed catalog with 11 items; bean balances use grams and tablea counts use pieces.
- Edge cases: Export both PDF and Excel after changing a stock balance.
- Invalid data: Share cancellation or unavailable viewer leaves Firestore unchanged and shows a usable error.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `No Firestore write; temporary share file` in the Firebase console or emulator UI.
2. Open Inventory → Export reports; generate PDF, then Excel; inspect each in the share sheet.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Files open with current item counts and separate weight and piece totals.
- Firebase or local state affected: `No Firestore write; temporary share file`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
