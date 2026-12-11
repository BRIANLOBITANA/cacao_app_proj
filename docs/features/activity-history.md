# Activity history

## Purpose
Show a chronological record of operational actions.

## Flow
1. A supported write adds an activity entry with actor, action, entity, description, and time.
2. Staff opens Activity and filters or pages through entries.
3. Staff opens a related record when a target is available.

## Inputs and outputs
Inputs are completed actions and list filters. Outputs are append-only activity entries and a paged list.

## Rules and edge cases
Activity entries identify the actor. Entries cannot be edited through the app. Missing targets can remain in history. A failed list read shows a retry state.

## Related code
`lib/data/activity_log_service.dart`, `lib/features/activity/presentation/activity_screen.dart`, `lib/models/activity_log.dart`.
