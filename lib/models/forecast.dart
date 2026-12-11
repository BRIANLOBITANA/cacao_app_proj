import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class Forecast {
  const Forecast({
    required this.periodMonth,
    this.calculatedSupplyG,
    required this.predictedSupplyG,
    required this.source,
    this.adjustedBy,
    this.adjustmentNote,
    this.expectedDemandG,
    this.seasonType,
    required this.generatedAt,
    this.actualSupplyG,
  });

  final String periodMonth;
  final int? calculatedSupplyG;
  final int predictedSupplyG;
  final ForecastSource source;
  final String? adjustedBy;
  final String? adjustmentNote;
  final int? expectedDemandG;
  final SeasonType? seasonType;
  final Timestamp generatedAt;
  final int? actualSupplyG;

  int get shortfallG =>
      seasonType == SeasonType.lean && (expectedDemandG ?? 0) > predictedSupplyG
      ? expectedDemandG! - predictedSupplyG
      : 0;

  factory Forecast.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    final season = data['seasonType'] as String?;
    return Forecast(
      periodMonth: snapshot.id,
      calculatedSupplyG: data['calculatedSupplyG'] as int?,
      predictedSupplyG: data['predictedSupplyG'] as int,
      source: ForecastSource.values.byWireValue(data['source'] as String),
      adjustedBy: data['adjustedBy'] as String?,
      adjustmentNote: data['adjustmentNote'] as String?,
      expectedDemandG: data['expectedDemandG'] as int?,
      seasonType: season == null ? null : SeasonType.values.byWireValue(season),
      generatedAt: data['generatedAt'] as Timestamp,
      actualSupplyG: data['actualSupplyG'] as int?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'calculatedSupplyG': calculatedSupplyG,
    'predictedSupplyG': predictedSupplyG,
    'source': source.wireValue,
    'adjustedBy': adjustedBy,
    'adjustmentNote': adjustmentNote,
    'expectedDemandG': expectedDemandG,
    'seasonType': seasonType?.wireValue,
    'generatedAt': generatedAt,
    'actualSupplyG': actualSupplyG,
  };
}
