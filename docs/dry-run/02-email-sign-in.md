# Feature: Email sign-in and sign-out

**What it does:** Email sign-in and sign-out in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/auth/presentation/lock_gate.dart; lib/main.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Existing officer account and operator-provided password.
- Edge cases: Try an empty email, mixed-case email, and a wrong password.
- Invalid data: Wrong password and unknown account stay at sign-in and leave Auth and Firestore unchanged.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `Firebase Authentication; users/{uid}` in the Firebase console or emulator UI.
2. On the login screen enter the existing officer email and its operator-supplied password, tap Sign in, then sign out in Profile.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Home opens for a matching active profile; the signed-out gate returns.
- Firebase or local state affected: `Firebase Authentication; users/{uid}`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
