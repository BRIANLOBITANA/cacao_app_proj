# Feature: Planning demand and quality settings

**What it does:** Planning demand and quality settings in the cacao purchasing and production workflow.
**Where it lives:** `lib/features/forecast/presentation/edit_planning_demand_dialog.dart; lib/data/quality_repository.dart`.

## Prerequisites
- Complete [reset and seed](00-reset.md). Use the existing admin UID listed in [seed data](data/README.md). Use the Android build connected to the approved dev/test project, or the Auth and Firestore emulators.
- Sign in with the operator-supplied password. For account changes, use only an emulator throwaway account.

## Test Data
- Happy path: Admin demand 35 kg and quality grade cutoffs from the app defaults.
- Edge cases: Try demand 0 kg and a boundary cut-off value.
- Invalid data: Officer writes are denied by rules; invalid grading order is rejected.
- Ready-to-load records: [seed-records.json](data/seed-records.json).

## Test Steps
1. Record the pre-test count and relevant values at `settings; forecasts` in the Firebase console or emulator UI.
2. As admin open planning or grading settings; set a fictional 35 kg demand; save; as officer retry.
3. Repeat with the named boundary input and then the invalid input. Capture the exact UI message and any network or rules error.
4. Compare the resulting screen and Firebase records with the expected result below.

## Expected Results
- Admin update persists and recalculates dependent view; officer write is denied.
- Firebase or local state affected: `settings; forecasts`. A rejected input must create no partial record. For read-only and export cases, verify that Firestore remains unchanged.
- Existing Auth accounts, `users/{uid}` profiles, and `usernames/{username}` links remain unchanged.

## Failure Signals
- Missing or duplicate records, an incorrect quantity or role, stale pending sync, unexpected `PERMISSION_DENIED`, or a crash. Check the app error message, Android logcat, network status, Firestore console or emulator UI, and rules output.

## Cleanup
- Restore the approved seeded snapshot using [00-reset.md](00-reset.md). Do not delete or edit existing accounts or profiles.
