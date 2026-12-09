import 'dart:async';

import 'package:cacao_app_prototype/features/forecast/presentation/forecast_screen.dart';
import 'package:cacao_app_prototype/models/harvest_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder _inMonth(String periodMonth, String text) => find.descendant(
  of: find.byKey(ValueKey(periodMonth)),
  matching: find.text(text),
);

HarvestRecord _record(String month, int grams, {String? id}) => HarvestRecord(
  id: id ?? '$month-$grams',
  periodMonth: month,
  weightG: grams,
  recordedBy: 'staff-fixture',
  recordedAt: Timestamp.fromDate(DateTime.utc(2026, 12)),
);

DateTime _december() => DateTime(2026, 12, 10);

void main() {
  testWidgets('forecasts from harvest records beyond the first 50', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final history = Completer<List<HarvestRecord>>();
    await tester.pumpWidget(
      MaterialApp(
        home: ForecastScreen(loadHistory: () => history.future, now: _december),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Insufficient history'), findsNothing);
    history.complete([
      for (var index = 0; index < 51; index++)
        _record('2026-10', 1000, id: 'recent-$index'),
      _record('2026-02', 0),
      _record('2026-01', 960000),
      _record('2025-01', 300000),
      _record('2025-01', 540000),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Harvest Outlook'), findsOneWidget);
    expect(find.text('Sample data'), findsNothing);
    expect(find.text('As of December 2026'), findsOneWidget);
    expect(_inMonth('2027-01', 'January 2027'), findsOneWidget);
    expect(_inMonth('2027-01', '900 kg'), findsOneWidget);
    expect(_inMonth('2027-01', 'Normal season'), findsNothing);
    expect(_inMonth('2027-02', 'February 2027'), findsOneWidget);
    expect(_inMonth('2027-02', '0 kg'), findsOneWidget);
    expect(_inMonth('2027-02', 'Lean season'), findsNothing);
    expect(_inMonth('2027-02', 'Low confidence'), findsOneWidget);
    expect(_inMonth('2027-03', 'March 2027'), findsOneWidget);
    expect(_inMonth('2027-03', 'Insufficient history'), findsOneWidget);
    expect(find.text('Estimated supply (kg)'), findsOneWidget);
    expect(find.byKey(const ValueKey('2027-04')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows insufficient history for all three months after an empty read',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ForecastScreen(loadHistory: () async => [], now: _december),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Insufficient history'), findsNWidgets(3));
      expect(find.text('0 kg'), findsNothing);
      expect(find.text('Estimated supply (kg)'), findsNothing);
    },
  );

  testWidgets('distinguishes load failure from empty history and can retry', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ForecastScreen(
          loadHistory: () async {
            if (++attempts == 1) throw StateError('Firestore unavailable');
            return [_record('2025-01', 12340)];
          },
          now: _december,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final error = find.text('Could not load harvest history from Firestore.');
    expect(error, findsOneWidget);
    expect(find.text('Insufficient history'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(error, findsNothing);
    expect(_inMonth('2027-01', '12.34 kg'), findsOneWidget);
  });

  testWidgets('reloads history after a confirmed record save', (tester) async {
    final records = <HarvestRecord>[];
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ForecastScreen(
          loadHistory: () async {
            reads++;
            return [...records];
          },
          now: _december,
          recordEntryBuilder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                records.add(_record('2026-01', 480000));
                Navigator.of(context).pop(true);
              },
              child: const Text('Confirm test save'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_inMonth('2027-01', 'Insufficient history'), findsOneWidget);
    await tester.tap(find.text('Record harvest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm test save'));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(_inMonth('2027-01', '480 kg'), findsOneWidget);
    expect(find.text('Harvest record saved.'), findsOneWidget);
  });
}
