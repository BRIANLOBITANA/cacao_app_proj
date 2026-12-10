# Inventory scan and reports

## Purpose
Open a stock item by code and inspect its balance and movement history.

## Flow
1. Staff scans or enters an item code.
2. The app looks up that inventory item and opens its detail view.
3. Staff reviews balances, movements, batches, counts, and the stock report.

## Inputs and outputs
Input is an inventory code or a report selection. Output is the matching item detail or report view.

## Rules and edge cases
An unknown code produces “Item code not found.” A camera read can be replaced with manual entry. Cached inventory may be shown while reconnecting.

## Related code
`lib/features/inventory/presentation/inventory_screen.dart`, `lib/data/inventory_repository.dart`.
