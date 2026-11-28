import 'package:flutter_test/flutter_test.dart';
import 'package:cacao_app_prototype/main.dart';

void main() {
  testWidgets('Cacao app loads splash and login UI elements', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CacaoApp());

    // Advance time past the initial 1-second delay and animation
    await tester.pump(const Duration(milliseconds: 3500));

    // Verify that the title and login elements exist
    expect(find.text('CACAO MONITORING APP'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
