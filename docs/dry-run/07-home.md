# Feature: Home dashboard and navigation

**What it does:** Home dashboard and navigation in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/home/presentation/home_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Seeded catalog has 11 items, three alerts, and 60 activity entries.
- Edge cases: Open at 320–360 dp width and with network unavailable.
- Invalid data: No staff profile, empty collection, or failed query shows a recoverable state.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `Read-only aggregate queries` in the Firebase console or emulator UI.
2. Open Home; tap each primary tile and the bottom Alerts and Profile tabs.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Each tile opens its destination and seeded counts appear without Firestore writes.
- Firebase or local state affected: `Read-only aggregate queries`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
