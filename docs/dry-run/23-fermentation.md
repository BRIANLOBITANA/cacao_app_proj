# Feature: Fermentation reminders and completion

**What it does:** Fermentation reminders and completion in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/inventory/presentation/fermentation_notice.dart; lib/features/inventory/fermentation_notifications.dart`.

## Prerequisites
- First complete [19-wet-receiving.md](19-wet-receiving.md) to create the linked workflow record.
- Complete [reset and seed](00-reset.md). Use the existing procurement officer UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Due fictional batch from earlier wet-receiving case; Box 1; 25 kg wet input.
- Edge cases: Complete with a smaller measured output and inspect overdue reminder.
- Invalid data: Output greater than input or duplicate completion is rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `fermentationBatches; alerts; Android notifications` in the Firebase console or emulator UI.
2. Open Inventory → In progress; open a due batch; complete with measured final weight.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Batch changes stage and due reminder is cancelled; a too-large output is rejected.
- Firebase or local state affected: `fermentationBatches; alerts; Android notifications`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
