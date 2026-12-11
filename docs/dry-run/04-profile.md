# Feature: Own profile and avatar

**What it does:** Own profile and avatar in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/profile/presentation/profile_screen.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Fictional display name Maya Salin; phone 09170000001; cooperative Amihan Cacao Cooperative; disposable avatar JPEG.
- Edge cases: Try a Unicode name “Niño Salin” and the configured maximum field lengths.
- Invalid data: Empty required name, unsupported image, and oversized image are rejected without overwriting the previous profile.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `users/{uid}` in the Firebase console or emulator UI.
2. Open Profile; edit display name and phone with fictional values; choose a disposable avatar image; save.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Only the signed-in users/{uid} profile changes and the new values render.
- Firebase or local state affected: `users/{uid}`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
