import 'package:cacao_app_prototype/features/forecast/data/sample_harvest_forecast.dart';
import 'package:cacao_app_prototype/features/forecast/presentation/forecast_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder _inMonth(String periodMonth, String text) => find.descendant(
  of: find.byKey(ValueKey(periodMonth)),
  matching: find.text(text),
);

void main() {
  testWidgets('shows the three calculated sample months on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: ForecastScreen()));

    expect(find.text('Harvest Outlook'), findsOneWidget);
    expect(find.text('Sample data'), findsOneWidget);
    expect(find.text('As of December 2026'), findsOneWidget);
    expect(_inMonth('2027-01', 'January 2027'), findsOneWidget);
    expect(_inMonth('2027-01', '900 kg'), findsOneWidget);
    expect(_inMonth('2027-01', 'Normal season'), findsOneWidget);
    expect(_inMonth('2027-02', 'February 2027'), findsOneWidget);
    expect(_inMonth('2027-02', 'Lean season'), findsOneWidget);
    expect(_inMonth('2027-02', 'Low confidence'), findsOneWidget);
    expect(_inMonth('2027-03', 'March 2027'), findsOneWidget);
    expect(find.byKey(const ValueKey('2027-04')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps a missing estimate distinct from a recorded zero', (
    tester,
  ) async {
    const input = HarvestForecastInput(
      referenceMonth: '2026-05',
      history: [
        (periodMonth: '2025-07', weightG: 0),
        (periodMonth: '2025-08', weightG: 12340),
      ],
    );
    await tester.pumpWidget(
      const MaterialApp(home: ForecastScreen(input: input)),
    );

    expect(_inMonth('2026-06', 'June 2026'), findsOneWidget);
    expect(_inMonth('2026-06', 'Insufficient history'), findsOneWidget);
    expect(_inMonth('2026-06', 'Low confidence'), findsNothing);
    expect(_inMonth('2026-07', '0 kg'), findsOneWidget);
    expect(_inMonth('2026-07', 'Low confidence'), findsOneWidget);
    expect(_inMonth('2026-07', 'Lean season'), findsNothing);
    expect(_inMonth('2026-08', '12.34 kg'), findsOneWidget);
  });
}
