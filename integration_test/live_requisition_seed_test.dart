// Read-only smoke test for the seven live requisition examples.
// Pass DEMO_OFFICER_PASSWORD with --dart-define when running on Android.
import 'package:cacao_app_prototype/core/app_services.dart';
import 'package:cacao_app_prototype/core/widgets/status_badge.dart';
import 'package:cacao_app_prototype/firebase_options.dart';
import 'package:cacao_app_prototype/main.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const password = String.fromEnvironment('DEMO_OFFICER_PASSWORD');
const code = 'SAMP2345';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('each live status opens its demo detail screen', (tester) async {
    expect(password, isNotEmpty, reason: 'Pass DEMO_OFFICER_PASSWORD.');
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    await auth.signOut();
    await auth.signInWithEmailAndPassword(
      email: 'demo.procurement@cacao-app.example',
      password: password,
    );
    await tester.pumpWidget(
      ProviderScope(
        child: CacaoApp(
          services: AppServices(
            firestore: FirebaseFirestore.instanceFor(app: app),
            auth: auth,
          ),
        ),
      ),
    );

    Future<void> waitFor(Finder finder) async {
      final deadline = DateTime.now().add(const Duration(seconds: 45));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(finder, findsWidgets);
    }

    final cabinet = find.text('Requisitions');
    await waitFor(cabinet);
    await tester.tap(cabinet);
    await waitFor(find.text('All statuses'));
    for (var i = 0; i < RequisitionStatus.values.length; i++) {
      final status = RequisitionStatus.values[i];
      await tester.tap(
        find.byType(DropdownButtonFormField<RequisitionStatus?>),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(statusLabel(status)).last);
      final number = 'REQ-$code-20261210-${(i + 1).toString().padLeft(4, '0')}';
      await waitFor(find.text(number));
      await tester.tap(find.text(number));
      await waitFor(find.textContaining('Notes: [DEMO]'));
      expect(find.text(number), findsWidgets);
      Navigator.of(tester.element(find.textContaining('Notes: [DEMO]').first))
          .pop();
      await tester.pumpAndSettle();
      await waitFor(find.byType(DropdownButtonFormField<RequisitionStatus?>));
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
