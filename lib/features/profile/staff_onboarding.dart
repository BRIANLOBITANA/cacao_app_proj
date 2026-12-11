import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../data/users_repository.dart';
import '../../models/firestore_enums.dart';

class StaffOnboarding {
  const StaffOnboarding(this.auth, this.users, {this.configureSecondaryAuth});

  final Future<void> Function(FirebaseAuth)? configureSecondaryAuth;

  final FirebaseAuth auth;
  final UsersRepository users;

  Future<bool> createStaff({
    required UserRole role,
    required String name,
    required String username,
    required String email,
  }) async {
    final normalizedName = name.trim();
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.isEmpty ||
        normalizedName.length > 120 ||
        !RegExp(r'^[a-z0-9_]{3,30}$').hasMatch(normalizedUsername) ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalizedEmail)) {
      throw ArgumentError('Enter a valid name, username, and email.');
    }

    // A separate app keeps the administrator's Authentication session intact.
    final app = await Firebase.initializeApp(
      name: 'staff-onboarding-${DateTime.now().microsecondsSinceEpoch}',
      options: auth.app.options,
    );
    try {
      final secondaryAuth = FirebaseAuth.instanceFor(app: app);
      await configureSecondaryAuth?.call(secondaryAuth);
      final random = Random.secure();
      final password = List.generate(
        32,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final createdUser = credential.user!;
      try {
        await users.createStaffProfile(
          role: role,
          uid: createdUser.uid,
          name: normalizedName,
          username: normalizedUsername,
          email: normalizedEmail,
        );
      } catch (_) {
        await createdUser.delete();
        rethrow;
      }
      try {
        await resendSetupEmail(normalizedEmail);
        return true;
      } catch (_) {
        return false;
      }
    } finally {
      await app.delete();
    }
  }

  Future<void> resendSetupEmail(String email) =>
      auth.sendPasswordResetEmail(email: email);
}
