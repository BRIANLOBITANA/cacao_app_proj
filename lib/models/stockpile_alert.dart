import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class StockpileAlert {
  const StockpileAlert({
    required this.forecastId,
    required this.message,
    required this.shortfallG,
    required this.status,
    required this.createdAt,
    this.acknowledgedBy,
    this.acknowledgedAt,
    this.requisitionId,
  });

  final String forecastId;
  final String message;

  /// Shortfall in grams at the time this alert fired.
  final int shortfallG;
  final StockpileAlertStatus status;
  final Timestamp createdAt;
  final String? acknowledgedBy;
  final Timestamp? acknowledgedAt;
  final String? requisitionId;

  factory StockpileAlert.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return StockpileAlert(
      forecastId: snapshot.id,
      message: data['message'] as String,
      shortfallG: data['shortfallG'] as int,
      status: StockpileAlertStatus.values.byWireValue(data['status'] as String),
      createdAt: data['createdAt'] as Timestamp,
      acknowledgedBy: data['acknowledgedBy'] as String?,
      acknowledgedAt: data['acknowledgedAt'] as Timestamp?,
      requisitionId: data['requisitionId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'message': message,
    'shortfallG': shortfallG,
    'status': status.wireValue,
    'createdAt': createdAt,
    'acknowledgedBy': acknowledgedBy,
    'acknowledgedAt': acknowledgedAt,
    'requisitionId': requisitionId,
  };
}
