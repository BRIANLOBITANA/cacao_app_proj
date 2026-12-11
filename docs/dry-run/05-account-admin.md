# Feature: Staff invitation and role management

**What it does:** Staff invitation and role management in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/profile/presentation/manage_users_screen.dart; lib/features/profile/staff_onboarding.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing admin UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Emulator-only throwaway staff identity dryrun.officer@example.invalid with officer role.
- Edge cases: Try duplicate username and a long display name.
- Invalid data: Officer actor cannot create users; duplicate identity must not create partial Auth, users, or usernames records.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `Auth; users/{uid}; usernames/{username}` in the Firebase console or emulator UI.
2. On Auth emulator as admin, open Profile → Manage users and invite a throwaway staff account.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- A throwaway Auth user, profile, and username link are created; ordinary officers are denied.
- Firebase or local state affected: `Auth; users/{uid}; usernames/{username}`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
