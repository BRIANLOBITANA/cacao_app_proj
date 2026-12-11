import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' hide LockState;

import 'package:cacao_app_prototype/core/security/lock_service.dart';
import 'package:cacao_app_prototype/core/security/pin_service.dart';
import 'package:cacao_app_prototype/core/staff_session.dart';
import 'package:cacao_app_prototype/data/users_repository.dart';
import 'package:cacao_app_prototype/features/auth/presentation/lock_gate.dart';
import 'package:cacao_app_prototype/features/profile/staff_onboarding.dart';
import 'package:cacao_app_prototype/models/firestore_enums.dart';

import 'requisition_workflow_test.dart'
    show host, authPort, firestorePort, project, seed, str;

class _InviteWithEmailOutage extends StaffOnboarding {
  _InviteWithEmailOutage(super.auth, super.users)
    : super(configureSecondaryAuth: _useEmulator);

  bool failDelivery = true;
  @override
  Future<void> resendSetupEmail(String email) async {
    if (failDelivery) throw StateError('Email delivery unavailable');
    await super.resendSetupEmail(email);
  }
}

Future<void> _useEmulator(FirebaseAuth auth) =>
    auth.useAuthEmulator(host, authPort, automaticHostMapping: false);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('password, PIN and staff management work with Android Firebase', (
    tester,
  ) async {
    final app = await Firebase.initializeApp(
      name: 'staff-test',
      options: const FirebaseOptions(
        apiKey: 'demo-api-key',
        appId: '1:123456789:android:abc123',
        messagingSenderId: '123456789',
        projectId: project,
      ),
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    await _useEmulator(auth);
    final db = FirebaseFirestore.instanceFor(app: app);
    db.useFirestoreEmulator(host, firestorePort, automaticHostMapping: false);
    final users = UsersRepository(db);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();
    final email = 'admin-$stamp@example.test';
    const password = 'emulator-staff-pass';
    final admin = (await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    )).user!;
    final profile = {
      'name': str('Test admin'),
      'username': str('admin_$stamp'),
      'email': str(email),
      'role': str('admin'),
      'createdAt': {'timestampValue': DateTime.now().toUtc().toIso8601String()},
    };
    await seed({'users/${admin.uid}': profile});
    await auth.signOut();
    var offset = Duration.zero;
    final lock = LockService(
      auth,
      PinService(),
      clock: () => DateTime.now().add(offset),
    );
    final states = <LockState>[];
    lock.addListener(() => states.add(lock.state));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          lockServiceProvider.overrideWith((_) => lock),
        ],
        child: const MaterialApp(
          home: LockGate(protectedApp: Scaffold(body: Text('Staff home'))),
        ),
      ),
    );

    Future<void> visible(String label) async {
      final deadline = DateTime.now().add(const Duration(seconds: 25));
      while (find.text(label).evaluate().isEmpty &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        find.text(label),
        findsWidgets,
        reason: 'Expected $label; lock state ${lock.state}',
      );
    }

    await visible('Log in');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, password);
    final login = find.widgetWithText(ElevatedButton, 'Log in');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.tap(login, warnIfMissed: false);
    await visible('Create a PIN');
    expect(states, isNot(contains(LockState.needsReauth)));
    await lock.setup('2580');
    await visible('Staff home');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    offset = const Duration(minutes: 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await visible('Enter your PIN');
    expect(await lock.enter('2580'), isTrue);
    await visible('Staff home');
    offset = LockService.window + const Duration(minutes: 1);
    lock.lock();
    await visible('Verify your account');
    expect(find.text(email), findsOneWidget);
    final switchAccount = find.widgetWithText(TextButton, 'Switch account');
    await tester.ensureVisible(switchAccount);
    await tester.pumpAndSettle();
    await tester.tap(switchAccount);
    await visible('Switch account?');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    offset = Duration.zero;
    await tester.enterText(find.byType(TextField).last, password);
    final verify = find.widgetWithText(ElevatedButton, 'Verify account');
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await visible('Staff home');

    final invites = _InviteWithEmailOutage(auth, users);
    final targetEmail = 'manager-$stamp@example.test';
    expect(
      await invites.createStaff(
        role: UserRole.manager,
        name: 'Manager',
        username: 'mgr_$stamp',
        email: targetEmail,
      ),
      isFalse,
    );
    expect(auth.currentUser?.uid, admin.uid);
    invites.failDelivery = false;
    await invites.resendSetupEmail(targetEmail);
    final targetUid = (await users.getUsername('mgr_$stamp'))!.uid;
    final original = (await users.getUser(targetUid))!;
    Future<void> rename(String username) => users.manageUser(
      adminUid: admin.uid,
      original: original,
      name: 'New manager',
      username: username,
      role: UserRole.admin,
      isActive: true,
    );
    final results = await Future.wait(
      [
        rename('a_$stamp'),
        rename('b_$stamp'),
      ].map((change) => change.then((_) => true, onError: (Object _) => false)),
    );
    expect(results.where((success) => success), hasLength(1));
    final changed = (await users.getUser(targetUid))!;
    expect(changed.role, UserRole.admin);
    expect(await users.getUsername('mgr_$stamp'), isNull);
    expect((await users.getUsername(changed.username))?.uid, targetUid);
    await users.manageUser(
      adminUid: admin.uid,
      original: changed,
      name: changed.name,
      username: changed.username,
      role: UserRole.procurementOfficer,
      isActive: false,
    );
    expect((await users.getUser(targetUid))!.isActive, isFalse);
    await expectLater(
      invites.createStaff(
        role: UserRole.manager,
        name: 'Duplicate',
        username: changed.username,
        email: 'retry-$stamp@example.test',
      ),
      throwsStateError,
    );
    // The failed invite rolls its Auth account back, so the same email can be retried.
    expect(
      await invites.createStaff(
        role: UserRole.manager,
        name: 'Retry',
        username: 'retry_$stamp',
        email: 'retry-$stamp@example.test',
      ),
      isTrue,
    );
    await seed({
      'users/${admin.uid}': {
        ...profile,
        'isActive': {'booleanValue': false},
      },
    });
    await visible('Your staff account is inactive. Contact an administrator.');
    expect(find.text('Staff home'), findsNothing);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
