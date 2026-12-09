import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/users_repository.dart';
import '../models/app_user.dart';

final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);
final authProvider = Provider((ref) => FirebaseAuth.instance);
final authUserProvider = StreamProvider(
  (ref) => ref.watch(authProvider).authStateChanges(),
);
final staffProvider = StreamProvider<AppUser?>((ref) {
  final user = ref.watch(authUserProvider).requireValue;
  if (user == null) return Stream.value(null);
  return UsersRepository(ref.watch(firestoreProvider)).watchUser(user.uid);
});
