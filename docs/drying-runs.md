# Drying runs

## Purpose
Track conversion of fermented beans into dried beans.

## Flow
1. Staff selects a fermented bean item and records the input weight.
2. The app deducts that input and opens a drying run.
3. Staff records final dried weight and the app posts dried stock and calculated weight loss.

## Inputs and outputs
Inputs are fermented item, input weight, dried item, output weight, and actor. Outputs are a drying run, linked movements, and updated inventory balances.

## Rules and edge cases
Weights must be positive and within available stock. The final output cannot exceed input. A completed run cannot be completed again. An interrupted batch must not leave one side of the stock transfer posted alone.

## Related code
`lib/data/inventory_repository.dart` `startDryingRun` and `completeDryingRun`, `lib/features/inventory/presentation/inventory_workflows_screen.dart`, `lib/models/drying_run.dart`.
