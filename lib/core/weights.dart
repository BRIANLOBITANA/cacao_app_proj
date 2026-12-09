/// Weight helpers. Storage is always integer grams; kilograms only exist as
/// text in the UI, and no doubles are used to convert between the two.

enum InspectionWeightError {
  totalRequired,
  totalNotPositive,
  defectiveRequired,
  defectiveNegative,
  defectiveExceedsTotal,
}

final RegExp _kgPattern = RegExp(r'^(-)?(\d+)(?:[.,](\d{1,3}))?$');

/// Parses a kilogram string such as `7.5` or `7,5` into grams (`7500`).
///
/// Returns `null` for empty or malformed text, including more than three
/// decimals (finer than a gram). A leading minus gives a negative result so
/// that validation can report it.
int? parseKgToGrams(String? text) {
  final match = _kgPattern.firstMatch((text ?? '').trim());
  if (match == null) return null;
  final whole = int.parse(match.group(2)!);
  final fraction = int.parse((match.group(3) ?? '').padRight(3, '0'));
  final grams = whole * 1000 + fraction;
  return match.group(1) == null ? grams : -grams;
}

/// Formats grams as kilograms without trailing zeros, for example `7.5`.
String formatKg(int grams) {
  final sign = grams < 0 ? '-' : '';
  final abs = grams.abs();
  final whole = abs ~/ 1000;
  final fraction = (abs % 1000).toString().padLeft(3, '0').replaceFirst(
    RegExp(r'0+$'),
    '',
  );
  return fraction.isEmpty ? '$sign$whole' : '$sign$whole.$fraction';
}

/// Defect rate as a percentage with one decimal, for example `7.5%`.
///
/// Truncates instead of rounding so the shown figure never crosses a grade
/// boundary that the exact rate has not crossed.
String formatDefectPercent(int defectiveWeightG, int totalWeightG) {
  if (totalWeightG <= 0) return '0.0%';
  final tenths = defectiveWeightG * 1000 ~/ totalWeightG;
  return '${tenths ~/ 10}.${tenths % 10}%';
}

/// Checks the two weights of an inspection. Returns `null` when valid.
InspectionWeightError? validateInspectionWeights({
  required int? totalWeightG,
  required int? defectiveWeightG,
}) {
  if (totalWeightG == null) return InspectionWeightError.totalRequired;
  if (totalWeightG <= 0) return InspectionWeightError.totalNotPositive;
  if (defectiveWeightG == null) return InspectionWeightError.defectiveRequired;
  if (defectiveWeightG < 0) return InspectionWeightError.defectiveNegative;
  if (defectiveWeightG > totalWeightG) {
    return InspectionWeightError.defectiveExceedsTotal;
  }
  return null;
}
