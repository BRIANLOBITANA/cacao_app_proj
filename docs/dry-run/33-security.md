# Feature: Firestore access controls

**What it does:** Firestore access controls in the cacao purchasing and production workflow.
**Where it lives:** `firestore.rules; test/rules/`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Emulator officer A UID, officer B UID, admin UID, and an unauthenticated context.
- Edge cases: Read alerts/dryrun-1 as A and B, then run a list query scoped to A.
- Invalid data: B and unauthenticated reads of A’s alert are denied; officer writes to settings and users are denied.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `users; alerts; activityLogs; operational collections` in the Firebase console or emulator UI.
2. Use Auth and Firestore emulators: read own alert, attempt another UID’s alert, then repeat unauthenticated.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Own read succeeds; wrong user and unauthenticated requests return PERMISSION_DENIED.
- Firebase or local state affected: `users; alerts; activityLogs; operational collections`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
