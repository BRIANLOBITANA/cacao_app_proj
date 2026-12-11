import 'dart:async';

import 'package:cacao_app_prototype/core/security/lock_service.dart';
import 'package:cacao_app_prototype/core/security/pin_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends Fake implements FirebaseAuth {
  final events = StreamController<User?>.broadcast();
  bool signedOut = false;
  User? user;

  @override
  Stream<User?> authStateChanges() => events.stream;

  @override
  User? get currentUser => user;

  @override
  Future<void> signOut() async {
    signedOut = true;
    user = null;
  }
}

class _User extends Fake implements User {
  @override
  String get uid => 'staff-a';
}

class _Pins extends PinService {
  bool cleared = false;

  @override
  Future<void> clear() async => cleared = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first signed-out auth event leaves checking state', (
    tester,
  ) async {
    final auth = _Auth();
    final pins = _Pins();
    final service = LockService(auth, pins);
    addTearDown(() async {
      service.dispose();
      await auth.events.close();
    });

    auth.events.add(null);
    await tester.pump();
    expect(service.state, LockState.signedOut);

    final signOut = service.signOut();
    await tester.pump();
    await signOut;
    expect(auth.signedOut, isTrue);
    expect(pins.cleared, isFalse);
    expect(service.state, LockState.signedOut);
  });

  testWidgets('sign-out cleanup runs before Firebase sign-out', (tester) async {
    final auth = _Auth()..user = _User();
    final pins = _Pins();
    final events = <String>[];
    final service = LockService(
      auth,
      pins,
      beforeSignOut: (uid) async {
        events.add('cleanup:$uid:${auth.signedOut}');
      },
    );
    addTearDown(() async {
      service.dispose();
      await auth.events.close();
    });

    final signOut = service.signOut();
    await tester.pump();
    await signOut;

    expect(events, ['cleanup:staff-a:false']);
    expect(auth.signedOut, isTrue);
    expect(pins.cleared, isFalse);
  });
}
