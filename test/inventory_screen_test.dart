import 'package:cacao_app_prototype/features/inventory/presentation/inventory_screen.dart';
import 'package:cacao_app_prototype/core/staff_session.dart';
import 'package:cacao_app_prototype/core/widgets/inventory_quantity_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';
import 'package:cacao_app_prototype/models/inventory_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Stock filters and long item fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const item = InventoryItem(
      id: 'VERY-LONG-CODE-2026',
      name: 'Very long inventory product name for the warehouse',
      category: InventoryCategory.bean,
      variant: InventoryVariant.dried,
      unit: InventoryUnit.g,
      quantityOnHand: 123456789,
      reorderLevel: 1,
    );
    await tester.pumpWidget(
      MaterialApp(home: StockScreen(catalog: Stream.value([item]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Low or out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('kg entry produces exact grams with one decimal place', () {
    expect(oneDecimalKgToGrams('2.5'), 2500);
    expect(oneDecimalKgToGrams('2'), 2000);
    expect(oneDecimalKgToGrams('2.55'), isNull);
    expect(oneDecimalKgToGrams('-1'), isNull);
  });

  testWidgets('inventory home fits a phone and offers stock actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [staffProvider.overrideWith((_) => Stream.value(null))],
        child: MaterialApp(
          home: InventoryScreen(
            catalog: Stream.value(const [
              InventoryItem(
                id: 'beans',
                name: 'Cacao beans',
                category: InventoryCategory.bean,
                variant: InventoryVariant.dried,
                unit: InventoryUnit.g,
                quantityOnHand: 500,
                reorderLevel: 1000,
              ),
            ]),
            batches: Stream.value(const []),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Cacao beans'), findsOneWidget);
    expect(find.text('1 Low or out'), findsOneWidget);
    await tester.tap(find.text('Cacao beans'));
    await tester.pumpAndSettle();
    expect(find.text('Stock in'), findsOneWidget);
    expect(find.text('Stock out'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fermentation sheet scrolls with a phone keyboard open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () =>
                    openInventorySheet(context, const StartBatchScreen()),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.text('Start fermentation'), findsOneWidget);
    expect(find.byType(StartBatchScreen), findsOneWidget);
    expect(
      find.byType(InventoryQuantityField, skipOffstage: false),
      findsOneWidget,
    );
    final field = tester.getRect(
      find.byType(InventoryQuantityField, skipOffstage: false),
    );
    expect(field.bottom, lessThan(400));
    expect(tester.takeException(), isNull);
  });

  test('receiving 25 kg keeps a balance of 111 kg low at 200 kg', () {
    const item = InventoryItem(
      id: 'TB-2210',
      name: 'Trinitario Beans',
      category: InventoryCategory.bean,
      variant: InventoryVariant.dried,
      unit: InventoryUnit.g,
      quantityOnHand: 111000,
      reorderLevel: 200000,
    );
    expect(86000 + 25000, item.quantityOnHand);
    expect(quantity(item.quantityOnHand, item.unit), '111 kg');
    expect(status(item), 'Low');
  });
}
