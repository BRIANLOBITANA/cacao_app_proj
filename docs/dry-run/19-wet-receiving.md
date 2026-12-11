# Feature: Wet-bean box receiving

**What it does:** Wet-bean box receiving in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/receiving/presentation/receiving_screen.dart`.

## Prerequisites
- First complete [10-requisition.md](10-requisition.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: 25 kg wet beans from fictional Amihan; Box 1; six-day fermentation.
- Edge cases: Try five- and seven-day durations and a partial 10 kg arrival.
- Invalid data: Occupied box and nonpositive weight are rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `receivings; fermentationBatches` in the Firebase console or emulator UI.
2. Select a wet-bean receipt; assign Box 1 and six days; record a 25 kg arrival.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Receiving creates a linked fermentation batch; occupied box and excess amount show validation.
- Firebase or local state affected: `receivings; fermentationBatches`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
