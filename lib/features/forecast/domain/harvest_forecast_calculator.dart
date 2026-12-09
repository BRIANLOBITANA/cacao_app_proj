typedef HarvestObservation = ({String periodMonth, int weightG});

enum HarvestSeason { lean, normal, peak }

class HarvestForecast {
  const HarvestForecast._({
    required this.periodMonth,
    required this.calculatedSupplyG,
    required this.matchingYears,
    required this.season,
  });

  final String periodMonth;
  final int? calculatedSupplyG;
  final int matchingYears;
  final HarvestSeason? season;

  bool get isLowConfidence => matchingYears == 1;
}

/// Forecasts the three calendar months following [referenceMonth].
///
/// Each observation contributes to its month total. History ends before the
/// reference month, so a month still in progress cannot affect the forecast.
/// The estimate is rounded to the nearest gram, with half grams rounded up.
/// Season thresholds use the mean before rounding.
List<HarvestForecast> calculateHarvestForecast({
  required Iterable<HarvestObservation> history,
  required String referenceMonth,
  int? annualMonthlyAverageG,
}) {
  final reference = _parseMonth(referenceMonth);
  if (DateTime.utc(reference.year, reference.month + 3).year > 9999) {
    throw ArgumentError.value(
      referenceMonth,
      'referenceMonth',
      'The forecast horizon must fit in YYYY-MM.',
    );
  }
  if (annualMonthlyAverageG != null && annualMonthlyAverageG < 0) {
    throw ArgumentError.value(
      annualMonthlyAverageG,
      'annualMonthlyAverageG',
      'The reference average must be nonnegative.',
    );
  }

  final monthlyTotals = <DateTime, int>{};
  for (final observation in history) {
    final month = _parseMonth(observation.periodMonth);
    if (observation.weightG < 0) {
      throw ArgumentError.value(
        observation.weightG,
        'weightG',
        'Harvest weight must be nonnegative.',
      );
    }
    if (month.isBefore(reference)) {
      monthlyTotals.update(
        month,
        (total) => total + observation.weightG,
        ifAbsent: () => observation.weightG,
      );
    }
  }

  return List.generate(3, (index) {
    final target = DateTime.utc(reference.year, reference.month + index + 1);
    var sumG = 0;
    var matchingYears = 0;
    for (final entry in monthlyTotals.entries) {
      if (entry.key.month == target.month && entry.key.year < target.year) {
        sumG += entry.value;
        matchingYears++;
      }
    }

    return HarvestForecast._(
      periodMonth:
          '${target.year.toString().padLeft(4, '0')}-'
          '${target.month.toString().padLeft(2, '0')}',
      calculatedSupplyG: matchingYears == 0
          ? null
          : (sumG + matchingYears ~/ 2) ~/ matchingYears,
      matchingYears: matchingYears,
      season: _classifySeason(sumG, matchingYears, annualMonthlyAverageG),
    );
  });
}

HarvestSeason? _classifySeason(int sumG, int years, int? referenceAverageG) {
  if (years == 0 || referenceAverageG == null || referenceAverageG == 0) {
    return null;
  }
  final scaledBaseline = sumG * 100;
  final referenceTotal = referenceAverageG * years;
  if (scaledBaseline < referenceTotal * 70) return HarvestSeason.lean;
  if (scaledBaseline > referenceTotal * 120) return HarvestSeason.peak;
  return HarvestSeason.normal;
}

final _monthPattern = RegExp(r'^[0-9]{4}-(0[1-9]|1[0-2])$');

DateTime _parseMonth(String value) {
  if (value.length != 7 ||
      !_monthPattern.hasMatch(value) ||
      value.startsWith('0000')) {
    throw FormatException(
      'Expected a calendar month in YYYY-MM format.',
      value,
    );
  }
  return DateTime.utc(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5)),
  );
}
