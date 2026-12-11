# Reset, seed, and restore

## Project and preserved records

The selected project is `cacao-app-9e4c8`, Firestore `(default)` in `asia-southeast1`. The project owner confirmed it is isolated dev/test. Preserve **all Firebase Auth accounts and their credentials and claims**, all `users/{uid}` profiles and descendants, and all `usernames/{username}` links. The refreshed inventory lists three preserved profiles. It lists no username documents. See [data roles](data/README.md).

The app uses Firebase Auth and Firestore. Android keeps a Firestore offline cache, SQLite numbering and review-picker databases, an inventory-today-checks database, secure PIN storage, temporary camera captures, and local scheduled reminders. The app dependencies do not include Firebase Storage, Realtime Database, Remote Config, or Cloud Functions. Verify their remote consoles independently before concluding those services contain no data. Do not remove unknown remote data.

## Approval gate

From the project root, run `node docs/dry-run/reset.mjs inspect`. Review every path in ignored `docs/dry-run/backup/pending-manifest.json`. The script prints only preserved UIDs and roles. Present the manifest, counts, and exact preserve list to the project owner and **wait for explicit approval of this specific snapshot**. Copy the approved file to `docs/dry-run/backup/approved-manifest.json` only after approval. The script refuses a changed path set or profile hash.

The first approved snapshot had 98 business documents and three preserved `users/{uid}` profiles. Its exact paths and outcome are in the [reset record](reset-review.md). That snapshot covered `activityLogs`, `alerts`, `cashiers`, `consolidators`, `deviceCodes`, `dryingRuns`, `fermentationBatches`, `forecasts`, `harvestRecords`, `inspections`, `inventoryItems`, `productionRuns`, `requisitions` including descendants, `stockCounts`, `stockMovements`, `suppliers`, and `weeklyPurchaseReminders`. It has been replaced with the fictional seed. This document alone does not authorize another deletion.

## Back up

After snapshot approval, from the project root run:

```powershell
npx -y firebase-tools@latest auth:export docs/dry-run/backup/auth-users.json --format=json --project=cacao-app-9e4c8
node docs/dry-run/reset.mjs backup
```

The Auth export is a safety copy only. Keep it ignored and access-controlled, and do not print or commit its contents. Verify that the Auth export parses and that `firestore-before.json` contains the approved paths and protected profiles. On a connected debug Android device, stop the app and copy its private `databases/`, `files/`, and `shared_prefs/` trees into the ignored backup folder using `adb exec-out run-as com.example.cacao_app_prototype tar -cf - ...`. The device's Android Keystore may prevent restoring secure PIN or Auth state on a different device, so preserve the original device image for a full local restore.

## Wipe and seed

Run `node docs/dry-run/reset.mjs wipe` only after verified backups and the separate path approval. It deletes exactly the approved Firestore business paths, deepest children first, using update-time preconditions. It never sends writes to Auth, `users`, or `usernames`. Then run `node docs/dry-run/reset.mjs seed` and `node docs/dry-run/reset.mjs verify-seed`. The 91 fictional documents in [seed-records.json](data/seed-records.json) are created only when no business documents remain.

For local Android state, stop the app, back up the private files above, then remove only the Firestore cache database, `databases/requisition_numbering/sequence.db`, `databases/review-picker.db`, and `databases/inventory_today_checks.db`, including their journal and WAL companions. Use `adb shell run-as com.example.cacao_app_prototype` with literal paths verified on that device. Clear temporary camera captures and cancel dry-run notifications through the app or Android notification settings. Preserve secure PIN and Auth storage unless testing the emulator-only first-run flow. Reopen the app and verify the signed-in profile still loads.

## Restore

Stop all testers. Run `node docs/dry-run/reset.mjs restore` from the project root to remove only recognized seed paths and recreate the backed-up Firestore business documents. The script refuses unknown business paths and rechecks the protected-profile hash. Restore local files from the original device backup or device image. The Auth export is for emergency recovery only because normal reset and restore never modify accounts. If Auth accounts differ, stop and investigate before using the export.

For repeat feature tests, return to the seeded state with the approved scoped wipe and seed sequence after taking a fresh backup and obtaining a fresh path approval. Never use `tool/reset_with_examples.mjs --apply` for this kit because its seed and backup scope differ.
