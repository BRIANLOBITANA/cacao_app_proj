import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String username;
  final String email;
  final UserRole role;
  final Timestamp createdAt;

  factory AppUser.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return AppUser(
      uid: snapshot.id,
      name: data['name'] as String,
      username: data['username'] as String,
      email: data['email'] as String,
      role: UserRole.values.byWireValue(data['role'] as String),
      createdAt: data['createdAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'username': username,
    'email': email,
    'role': role.wireValue,
    'createdAt': createdAt,
  };
}
