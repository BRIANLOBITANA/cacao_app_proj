import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/staff_session.dart';
import '../../data/forecasting_repository.dart';
import '../../data/weekly_purchasing.dart';

final planningForecastsProvider = Provider(
  (ref) => ForecastingRepository(ref.watch(firestoreProvider)),
);
final _weeklyPurchasingProvider = Provider(
  (ref) => WeeklyPurchasing(ref.watch(firestoreProvider)),
);

final stockpileAlertsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(planningForecastsProvider).watchStockpileAlerts(),
);
final weeklyPurchaseReminderProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(_weeklyPurchasingProvider).watchLatest(),
);

final purchasingPlanningRefreshProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final forecasts = ref.watch(planningForecastsProvider);
  final weekly = ref.watch(_weeklyPurchasingProvider);
  final now = DateTime.now();
  final timer = Timer(const Duration(minutes: 15), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  await Future.wait([
    forecasts.refreshStockpileAlerts(manilaCalendarTime(now)),
    weekly.refresh(now),
  ]);
}, retry: (count, error) => null);
