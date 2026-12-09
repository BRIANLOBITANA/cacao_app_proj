import 'package:cloud_firestore/cloud_firestore.dart';

class UsernameEntry {
  const UsernameEntry({
    required this.username,
    required this.email,
    required this.uid,
  });

  final String username;
  final String email;
  final String uid;

  factory UsernameEntry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return UsernameEntry(
      username: snapshot.id,
      email: data['email'] as String,
      uid: data['uid'] as String,
    );
  }

  Map<String, dynamic> toFirestore() => {'email': email, 'uid': uid};
}
