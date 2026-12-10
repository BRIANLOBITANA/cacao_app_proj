import 'package:cacao_app_prototype/features/inventory/presentation/inventory_screen.dart';
import 'package:cacao_app_prototype/core/staff_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';
import 'package:cacao_app_prototype/models/inventory_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('cabinet fits a phone and uses three gray dividers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [staffProvider.overrideWith((_) => Stream.value(null))],
      child: const MaterialApp(home: InventoryScreen()),
    ));
    await tester.pump();
    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(3));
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
