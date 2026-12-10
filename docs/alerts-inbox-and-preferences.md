# Alerts inbox and preferences

## Purpose
Present operational warnings to staff and record what they have read.

## Flow
1. The app watches alerts for the current user.
2. Staff opens Alerts, filters the list, and opens an alert target.
3. Staff marks one or all alerts as read and may change warning preferences in Profile.

## Inputs and outputs
Inputs are alert type, target, read action, and preference changes. Outputs are inbox state and navigation to the related record.

## Rules and edge cases
Alerts are tied to a user. Missing targets show an unavailable-record message. A failed read update leaves the alert visible and shows an error. Low-stock warnings use the item's reorder level.

## Related code
`lib/data/alerts_repository.dart`, `lib/features/alerts/presentation/alerts_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/core/navigation/entity_navigator.dart`.
