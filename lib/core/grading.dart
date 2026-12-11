import '../models/firestore_enums.dart';

/// Number of most recent inspections that decide a supplier's current grade.
const int recentInspectionCount = 5;

/// Upper (exclusive) defect-rate limits of grades A, B and C. A rate at or
/// above [cMax] is grade D. Values are fractions, so 5% is `0.05`.
class GradeCutoffs {
  const GradeCutoffs({this.aMax = 0.05, this.bMax = 0.10, this.cMax = 0.15});

  /// Used when the `settings` documents are missing.
  static const GradeCutoffs standard = GradeCutoffs();

  final double aMax;
  final double bMax;
  final double cMax;
}

/// The part of an inspection that matters for grading.
class InspectionSample {
  const InspectionSample({
    required this.inspectedAt,
    required this.totalWeightG,
    required this.defectiveWeightG,
  });

  final DateTime inspectedAt;
  final int totalWeightG;
  final int defectiveWeightG;
}

/// Grade for one defect rate (a fraction, not a percentage).
///
/// Boundaries belong to the worse grade: exactly 5% is B, 10% is C, 15% is D.
SupplierGrade gradeForRate(
  double rate, [
  GradeCutoffs cutoffs = GradeCutoffs.standard,
]) {
  if (rate < cutoffs.aMax) return SupplierGrade.a;
  if (rate < cutoffs.bMax) return SupplierGrade.b;
  if (rate < cutoffs.cMax) return SupplierGrade.c;
  return SupplierGrade.d;
}

/// Grade of a single delivery from its own weights.
SupplierGrade gradeForWeights({
  required int totalWeightG,
  required int defectiveWeightG,
  GradeCutoffs cutoffs = GradeCutoffs.standard,
}) {
  if (totalWeightG <= 0) {
    throw ArgumentError.value(totalWeightG, 'totalWeightG', 'must be > 0');
  }
  return gradeForRate(defectiveWeightG / totalWeightG, cutoffs);
}

/// Supplier grade from the pooled defect rate of the latest [count]
/// inspections, ordered by `inspectedAt` (not by creation time).
///
/// Pooled means `sum(defective) / sum(total)`, so a small delivery counts less
/// than a big one. Returns `null` when there is nothing to grade.
SupplierGrade? supplierGrade(
  Iterable<InspectionSample> samples, {
  GradeCutoffs cutoffs = GradeCutoffs.standard,
  int count = recentInspectionCount,
}) {
  final recent = latestSamples(samples, count: count);
  var total = 0;
  var defective = 0;
  for (final sample in recent) {
    total += sample.totalWeightG;
    defective += sample.defectiveWeightG;
  }
  if (recent.isEmpty || total <= 0) return null;
  return gradeForRate(defective / total, cutoffs);
}

/// Floor the pooled rate to basis points. Grade cutoffs still use the exact ratio.
int defectRateBps(int defectiveWeightG, int totalWeightG) {
  if (totalWeightG <= 0 ||
      defectiveWeightG < 0 ||
      defectiveWeightG > totalWeightG) {
    throw ArgumentError('Defect weight must be between zero and the total.');
  }
  return (BigInt.from(defectiveWeightG) *
          BigInt.from(10000) ~/
          BigInt.from(totalWeightG))
      .toInt();
}

/// The newest [count] samples by `inspectedAt`, newest first.
List<InspectionSample> latestSamples(
  Iterable<InspectionSample> samples, {
  int count = recentInspectionCount,
}) {
  final sorted = samples.toList()
    ..sort((a, b) => b.inspectedAt.compareTo(a.inspectedAt));
  return sorted.take(count).toList();
}
