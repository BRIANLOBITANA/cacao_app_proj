# Feature: Harvest records and forecast

**What it does:** Harvest records and forecast in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/forecast/presentation/forecast_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Fictional monthly harvest totals of 42 kg, 38 kg, and 31 kg for three prior months.
- Edge cases: Try missing month and sparse history.
- Invalid data: Negative harvest and invalid month are rejected without creating a forecast.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `harvestRecords; forecasts; stockpileAlerts` in the Firebase console or emulator UI.
2. Open Harvest Outlook; add monthly fictional harvest totals; refresh forecast and inspect lean-season alert.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Historical records and forecast month update; alert reflects projected shortfall.
- Firebase or local state affected: `harvestRecords; forecasts; stockpileAlerts`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
