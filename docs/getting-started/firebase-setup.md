# Firebase setup for collaborators

This Android app uses the shared Firebase project `cacao-app-9e4c8`, its Cloud Firestore `(default)` database in `asia-southeast1` (Singapore), and Firebase Authentication. The Android package name is `com.example.cacao_app_prototype`.

## Get access

Ask a project administrator to grant your Google account access to `cacao-app-9e4c8`. You need access to inspect the project, and a role with Firebase Rules deployment permissions if you will publish rules. Your Google account for the Firebase console and CLI is separate from the email/password staff account used inside the app.

Install the [Firebase CLI](https://firebase.google.com/docs/cli) and sign in with the Google account that has project access. If the CLI already uses another account, add yours and select it for this checkout.

```sh
firebase login:add
firebase login:list
firebase login:use YOUR_GOOGLE_ACCOUNT_EMAIL
firebase firestore:databases:list --project cacao-app-9e4c8
```

The database list should contain `projects/cacao-app-9e4c8/databases/(default)` in `asia-southeast1`. If the command returns HTTP 403, confirm that you selected the account granted access to the new project and ask a project administrator to check your permissions.

## Use the shared Android configuration

Pull the latest changes from the repository, then check these tracked files from the project root:

| File | Expected value |
| --- | --- |
| `.firebaserc` | Default project `cacao-app-9e4c8` |
| `firebase.json` | Android project `cacao-app-9e4c8` and Firestore database `(default)` |
| `android/app/google-services.json` | Project `cacao-app-9e4c8` and package `com.example.cacao_app_prototype` |
| `lib/firebase_options.dart` | Android `projectId` `cacao-app-9e4c8` |

These files already contain the Android app configuration. If your checkout still references `tablea-ops`, update it from the shared repository before running the app. Android is the configured Firebase platform in this project.

Install dependencies and run on a connected Android device or emulator:

```sh
flutter pub get
flutter devices
flutter run -d YOUR_ANDROID_DEVICE_ID
```

Use an Android device ID shown by `flutter devices`. Run `flutter analyze` and `flutter test` to check the checkout.

## Sign in to the app

Ask an administrator for a staff account in the **new** Firebase project. Email/Password sign-in is enabled there. Each Authentication user needs a Firestore document at `users/{UID}`, where `{UID}` is that user's Authentication UID. The profile must contain `name`, `username`, `email`, `role`, and a Firestore timestamp `createdAt`. The supported roles are `admin` and `procurement_officer`. The app signs out if this profile is missing. Keep passwords in Firebase Authentication, outside Firestore and repository files.

## Publish Firestore rules

A collaborator authorized to publish rules can deploy the tracked `firestore.rules` file from the project root:

```sh
firebase deploy --only firestore:rules --project cacao-app-9e4c8
```

Check that the command reports `released rules firestore.rules to cloud.firestore`. The deployed release is `projects/cacao-app-9e4c8/releases/cloud.firestore`. Review rules changes before deployment because this command publishes them to the shared database. See [Firebase's rules deployment guide](https://firebase.google.com/docs/rules/manage-deploy).

## Troubleshooting

- **CLI HTTP 403:** Confirm the active Google account with `firebase login:list`, select the authorized account with `firebase login:use YOUR_GOOGLE_ACCOUNT_EMAIL`, and check its project access.
- **`No staff profile exists for this account`:** Ask an administrator to create `users/{UID}` in the new Firestore database for your Authentication UID.
- **Rules upload fails:** Record the exact error from `firebase deploy --only firestore:rules --project cacao-app-9e4c8` and ask a project administrator to check your Rules permissions and the Firebase Rules API.
