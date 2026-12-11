# Feature: Activity history, filters, paging

**What it does:** Activity history, filters, paging in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/activity/presentation/activity_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Seeded 60 fictional activity entries across three existing staff UIDs.
- Edge cases: Scroll through page boundary 50→51 and switch filters.
- Invalid data: A second user must not see an event outside their allowed activity scope.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `activityLogs` in the Firebase console or emulator UI.
2. Open Home → Recent activity → View all; filter by action and scroll past 50 entries.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Only allowed activity entries appear; paging adds rows without duplicates.
- Firebase or local state affected: `activityLogs`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
