# Feature: Password change and reset

**What it does:** Password change and reset in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/profile/presentation/profile_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Emulator-only throwaway account. Current password is supplied by its creator; new password is a locally chosen strong value.
- Edge cases: Try incorrect current password and mismatched confirmation.
- Invalid data: A failed reauthentication or weak password leaves the old password working.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `Firebase Authentication` in the Firebase console or emulator UI.
2. On Auth emulator with a throwaway account, open Profile → Change password; enter its current and new passwords.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Old password fails after successful change; new password works; existing accounts are untouched.
- Firebase or local state affected: `Firebase Authentication`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
