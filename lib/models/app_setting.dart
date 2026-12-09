import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class AppSetting {
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedBy,
    required this.updatedAt,
  });

  final SettingKey key;
  final num value;
  final String updatedBy;
  final Timestamp updatedAt;

  factory AppSetting.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot, [
    SnapshotOptions? options,
  ]) {
    final data = snapshot.data()!;
    return AppSetting(
      key: SettingKey.values.byWireValue(snapshot.id),
      value: data['value'] as num,
      updatedBy: data['updatedBy'] as String,
      updatedAt: data['updatedAt'] as Timestamp,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'value': value,
    'updatedBy': updatedBy,
    'updatedAt': updatedAt,
  };
}
