import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/quality_repository.dart';
import '../data/suppliers_repository.dart';

/// Repositories for the Supplier Quality screens, created once in `main()`.
///
/// Screens read this through [AppScope] and never touch Firestore directly.
class AppServices {
  AppServices({required FirebaseFirestore firestore, required FirebaseAuth auth})
    : quality = QualityRepository(firestore),
      suppliers = SuppliersRepository(firestore),
      _auth = auth;

  final QualityRepository quality;
  final SuppliersRepository suppliers;
  final FirebaseAuth _auth;

  /// The uid of the signed-in staff member, or null when logged out.
  String? get currentUserId => _auth.currentUser?.uid;
}

/// Provides [AppServices] to the widget tree. Without Firebase (tests, other
/// platforms) the services are null and data screens show a notice.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices? services;

  static AppServices? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()?.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
