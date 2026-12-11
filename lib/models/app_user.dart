import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_enums.dart';

class NotificationPreferences {
  const NotificationPreferences({
    this.requisitions = true,
    this.lowStock = true,
    this.fermentation = true,
    this.quality = true,
  });

  final bool requisitions;
  final bool lowStock;
  final bool fermentation;
  final bool quality;

  bool allows(AlertType type) => switch (type) {
    AlertType.requisition => requisitions,
    AlertType.lowStock => lowStock,
    AlertType.fermentation => fermentation,
    AlertType.quality => quality,
    AlertType.system => true,
  };

  NotificationPreferences copyWith({
    bool? requisitions,
    bool? lowStock,
    bool? fermentation,
    bool? quality,
  }) => NotificationPreferences(
    requisitions: requisitions ?? this.requisitions,
    lowStock: lowStock ?? this.lowStock,
    fermentation: fermentation ?? this.fermentation,
    quality: quality ?? this.quality,
  );

  factory NotificationPreferences.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const NotificationPreferences();
    return NotificationPreferences(
      requisitions: data['requisitions'] as bool? ?? true,
      lowStock: data['lowStock'] as bool? ?? true,
      fermentation: data['fermentation'] as bool? ?? true,
      quality: data['quality'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
    'requisitions': requisitions,
    'lowStock': lowStock,
    'fermentation': fermentation,
    'quality': quality,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPreferences &&
          requisitions == other.requisitions &&
          lowStock == other.lowStock &&
          fermentation == other.fermentation &&
          quality == other.quality;

  @override
  int get hashCode =>
      Object.hash(requisitions, lowStock, fermentation, quality);
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    required this.createdAt,
    this.isActive = true,
    this.phone,
    this.coOpName,
    this.avatarBase64,
    this.notificationPreferences = const NotificationPreferences(),
  });

  final String uid;
  final String name;
  final String username;
  final String email;
  final UserRole role;
  final Timestamp createdAt;
  final bool isActive;
  final String? phone;
  final String? coOpName;
  String get displayCoOpName =>
      coOpName?.isNotEmpty == true ? coOpName! : 'San Pedro Cacao Co-op';
  final String? avatarBase64;
  final NotificationPreferences notificationPreferences;

  AppUser copyWith({
    String? name,
    String? phone,
    String? coOpName,
    bool clearPhone = false,
    String? avatarBase64,
    bool clearAvatar = false,
    NotificationPreferences? notificationPreferences,
  }) => AppUser(
    uid: uid,
    name: name ?? this.name,
    username: username,
    email: email,
    role: role,
    createdAt: createdAt,
    isActive: isActive,
    phone: clearPhone ? null : (phone ?? this.phone),
    coOpName: coOpName ?? this.coOpName,
    avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
    notificationPreferences:
        notificationPreferences ?? this.notificationPreferences,
  );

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
      isActive: data['isActive'] as bool? ?? true,
      phone: data['phone'] as String?,
      coOpName: data['coOpName'] as String?,
      avatarBase64: data['avatarBase64'] as String?,
      notificationPreferences: NotificationPreferences.fromMap(
        data['notificationPreferences'] as Map<String, dynamic>?,
      ),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'username': username,
    'email': email,
    'role': role.wireValue,
    'isActive': isActive,
    'createdAt': createdAt,
    if (phone != null) 'phone': phone,
    if (coOpName != null) 'coOpName': coOpName,
    if (avatarBase64 != null) 'avatarBase64': avatarBase64,
    'notificationPreferences': notificationPreferences.toMap(),
  };
}
