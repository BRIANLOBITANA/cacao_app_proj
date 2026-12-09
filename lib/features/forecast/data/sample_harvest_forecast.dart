import '../domain/harvest_forecast_calculator.dart';

class HarvestForecastInput {
  const HarvestForecastInput({
    required this.referenceMonth,
    required this.history,
    this.annualMonthlyAverageG,
  });

  final String referenceMonth;
  final List<HarvestObservation> history;
  final int? annualMonthlyAverageG;
}

const sampleHarvestForecast = HarvestForecastInput(
  referenceMonth: '2026-12',
  annualMonthlyAverageG: 1000000,
  history: [
    (periodMonth: '2025-01', weightG: 300000),
    (periodMonth: '2025-01', weightG: 540000),
    (periodMonth: '2026-01', weightG: 960000),
    (periodMonth: '2026-02', weightG: 0),
  ],
);
