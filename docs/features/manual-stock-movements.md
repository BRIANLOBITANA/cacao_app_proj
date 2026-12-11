# Manual stock movements

## Purpose
Record a justified stock entry or dispatch and reverse a permitted mistake.

## Flow
1. Staff selects an item, direction, quantity, and reason.
2. The app writes the movement and adjusts the item balance in one batch.
3. An eligible entry can be reversed with a linked opposite movement.

## Inputs and outputs
Inputs are item, direction, positive quantity, reason, and actor. Outputs are a stock movement, updated balance, activity entry, and any low-stock alert.

## Rules and edge cases
Stock cannot be dispatched beyond the available balance. Purchase and fermentation movements cannot be undone through manual reversal. A reversal is identified by its source movement. Failed writes leave the balance unchanged.

## Related code
`lib/data/inventory_repository.dart` `recordMovement` and `reverseMovement`, `lib/models/stock_movement.dart`, `lib/features/inventory/presentation/inventory_screen.dart`.
