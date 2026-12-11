# Harvest history and forecast

## Purpose
Estimate future cacao supply and warn staff about a lean-season shortfall.

## Flow
1. Staff records a supplier or combined harvest total for a calendar month.
2. The app calculates a monthly forecast from available historical observations.
3. Authorized staff may save a prediction override and its reason.
4. The app displays coverage or stockpile warnings for the forecast month.

## Inputs and outputs
Inputs are month, harvest weight, expected demand, and optional manual prediction. Outputs are harvest records, forecast documents, and stockpile alerts.

## Rules and edge cases
Missing history is different from a recorded zero. Duplicate forecast months use one month key. Manual predictions remain distinct from calculated baselines. Failed writes show an error and can be retried.

## Related code
`lib/data/forecasting_repository.dart`, `lib/features/forecast/domain/harvest_forecast_calculator.dart`, `lib/features/forecast/presentation/forecast_screen.dart`.
