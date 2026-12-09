import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/forecast.dart';
import '../models/harvest_record.dart';
import '../models/stockpile_alert.dart';

class ForecastingRepository {
  const ForecastingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<HarvestRecord> get harvestRecords => _firestore
      .collection('harvestRecords')
      .withConverter<HarvestRecord>(
        fromFirestore: HarvestRecord.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<HarvestRecord?> getHarvestRecord(String harvestRecordId) async {
    final snapshot = await harvestRecords.doc(harvestRecordId).get();
    return snapshot.data();
  }

  Stream<List<HarvestRecord>> watchHarvestRecords({int limit = 50}) =>
      harvestRecords
          .orderBy('periodMonth', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<Forecast> get forecasts => _firestore
      .collection('forecasts')
      .withConverter<Forecast>(
        fromFirestore: Forecast.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<Forecast?> getForecast(String periodMonth) async {
    final snapshot = await forecasts.doc(periodMonth).get();
    return snapshot.data();
  }

  Stream<List<Forecast>> watchForecasts({int limit = 50}) => forecasts
      .orderBy(FieldPath.documentId, descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<StockpileAlert> get stockpileAlerts => _firestore
      .collection('stockpileAlerts')
      .withConverter<StockpileAlert>(
        fromFirestore: StockpileAlert.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<StockpileAlert?> getStockpileAlert(String forecastId) async {
    final snapshot = await stockpileAlerts.doc(forecastId).get();
    return snapshot.data();
  }

  Stream<List<StockpileAlert>> watchStockpileAlerts({int limit = 50}) =>
      stockpileAlerts
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
}
