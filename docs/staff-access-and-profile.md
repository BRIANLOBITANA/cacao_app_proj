# Staff access and profile

## Purpose
Identify staff, show their role, and let them maintain their own account details.

## Flow
1. Staff signs in with the configured Firebase account.
2. The app loads `users/{uid}` and opens the home screen only for an available staff profile.
3. Staff opens Profile to edit permitted details, avatar, password, and alert preferences, or signs out.

## Inputs and outputs
Inputs are account credentials and profile edits. Outputs are an authenticated session and updated profile. Password changes go through Firebase Authentication.

## Rules and edge cases
Roles are `admin` and `procurement_officer`. A missing profile prevents entry. An offline or failed profile read shows a retry state. Credentials are not stored in Firestore profile fields.

## Related code
`lib/core/staff_session.dart`, `lib/features/splash/presentation/splash_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/data/users_repository.dart`.

## Staff example
The live project has a procurement-officer example account at `gianferd12@gmail.com`. The password was supplied in this chat and is kept outside repository files. The account can sign in and read its staff profile. Admins currently provision Authentication accounts outside the app, then create the matching staff profile and username lookup.
