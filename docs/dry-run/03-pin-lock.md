# Feature: PIN setup, lock, and unlock

**What it does:** PIN setup, lock, and unlock in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/auth/presentation/pin_setup_screen.dart; lib/features/auth/presentation/pin_entry_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Emulator throwaway account with PIN 4826.
- Edge cases: Try 4 digits, 6 digits (482637), and a wrong PIN three times.
- Invalid data: Empty, alphabetic, or 3-digit PIN is rejected. Existing device PINs are never reset.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `Android secure storage staff_pin_v1_{uid}` in the Firebase console or emulator UI.
2. Set a 4-digit PIN in the emulator, background the app, reopen it, and enter the PIN.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- The app unlocks only on the correct PIN and records failed attempts locally.
- Firebase or local state affected: `Android secure storage staff_pin_v1_{uid}`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
