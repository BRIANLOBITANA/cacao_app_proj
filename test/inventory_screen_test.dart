import 'package:cacao_app_prototype/features/inventory/presentation/inventory_screen.dart';
import 'package:cacao_app_prototype/core/staff_session.dart';
import 'package:cacao_app_prototype/core/widgets/inventory_quantity_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';
import 'package:cacao_app_prototype/models/inventory_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('kg entry produces exact grams with one decimal place', () {
    expect(oneDecimalKgToGrams('2.5'), 2500);
    expect(oneDecimalKgToGrams('2'), 2000);
    expect(oneDecimalKgToGrams('2.55'), isNull);
    expect(oneDecimalKgToGrams('-1'), isNull);
  });

  testWidgets('inventory home fits a phone and shows actions', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [staffProvider.overrideWith((_) => Stream.value(null))],
        child: MaterialApp(
          home: InventoryScreen(
            catalog: Stream.value(const []),
            batches: Stream.value(const []),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Stock'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Settings'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Manage stock'), findsOneWidget);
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
    expect(find.byType(InventoryQuantityField, skipOffstage: false), findsOneWidget);
    final field = tester.getRect(find.byType(InventoryQuantityField, skipOffstage: false));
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
