import 'package:cloud_firestore/cloud_firestore.dart';

class Cashier {
  const Cashier({required this.id, required this.name, required this.isActive});

  final String id;
  final String name;
  final bool isActive;

  factory Cashier.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Cashier(
      id: snapshot.id,
      name: data['name'] as String,
      isActive: data['isActive'] as bool,
    );
  }

  Map<String, dynamic> toFirestore() => {'name': name, 'isActive': isActive};
}
