import 'package:cloud_firestore/cloud_firestore.dart';

class Consolidator {
  const Consolidator({
    required this.id,
    required this.name,
    this.phone,
    required this.isActive,
  });

  final String id;
  final String name;
  final String? phone;
  final bool isActive;

  factory Consolidator.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return Consolidator(
      id: snapshot.id,
      name: data['name'] as String,
      phone: data['phone'] as String?,
      isActive: data['isActive'] as bool,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'phone': phone,
    'isActive': isActive,
  };
}
