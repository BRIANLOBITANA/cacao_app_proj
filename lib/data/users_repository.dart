import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_log.dart';
import '../models/app_setting.dart';
import '../models/app_user.dart';
import '../models/firestore_enums.dart';
import '../models/username_entry.dart';
import 'activity_log_service.dart';

class UsersRepository {
  const UsersRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const int maxAvatarBase64Length = 250000;

  CollectionReference<AppUser> get users => _firestore
      .collection('users')
      .withConverter<AppUser>(
        fromFirestore: AppUser.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<AppUser?> getUser(String uid) async {
    final snapshot = await users.doc(uid).get();
    return snapshot.data();
  }

  Stream<AppUser?> watchUser(String uid) =>
      users.doc(uid).snapshots().map((snapshot) => snapshot.data());

  Stream<List<AppUser>> watchUsers({int limit = 50}) => users
      .orderBy('name')
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Future<void> createOfficerProfile({
    required String uid,
    required String name,
    required String username,
    required String email,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final legacyUsers = await users
        .where('username', isEqualTo: normalizedUsername)
        .limit(1)
        .get();
    if (legacyUsers.docs.isNotEmpty) {
      throw StateError('Username is already in use.');
    }
    final profile = users.doc(uid);
    final usernameEntry = usernames.doc(normalizedUsername);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(usernameEntry);
      if (existing.exists) throw StateError('Username is already in use.');
      transaction.set(
        profile,
        AppUser(
          uid: uid,
          name: name.trim(),
          username: normalizedUsername,
          email: email.trim().toLowerCase(),
          role: UserRole.procurementOfficer,
          createdAt: Timestamp.now(),
        ),
      );
      transaction.set(
        usernameEntry,
        UsernameEntry(
          username: normalizedUsername,
          email: email.trim().toLowerCase(),
          uid: uid,
        ),
      );
    });
  }

  Future<void> updateProfile({
    required String uid,
    required String name,
    String? coOpName,
    String? phone,
    String? avatarBase64,
    bool clearAvatar = false,
    NotificationPreferences? notificationPreferences,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 120) {
      throw ArgumentError('Name must be between 1 and 120 characters.');
    }
    final trimmedPhone = phone?.trim();
    final trimmedCoOpName = coOpName?.trim();
    if (trimmedCoOpName != null && trimmedCoOpName.length > 120) {
      throw ArgumentError('Co-op name must be 120 characters or fewer.');
    }
    if (trimmedPhone != null && trimmedPhone.length > 30) {
      throw ArgumentError('Phone number must be 30 characters or fewer.');
    }
    if (avatarBase64 != null && avatarBase64.length > maxAvatarBase64Length) {
      throw ArgumentError('Avatar image is too large.');
    }

    final updates = <String, dynamic>{
      'name': trimmedName,
      if (trimmedCoOpName != null)
        'coOpName': trimmedCoOpName.isEmpty
            ? FieldValue.delete()
            : trimmedCoOpName,
      'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
          ? FieldValue.delete()
          : trimmedPhone,
      'notificationPreferences': ?notificationPreferences?.toMap(),
    };
    if (clearAvatar) {
      updates['avatarBase64'] = FieldValue.delete();
    } else if (avatarBase64 != null) {
      updates['avatarBase64'] = avatarBase64;
    }

    final batch = _firestore.batch();
    batch.update(_firestore.collection('users').doc(uid), updates);
    ActivityLogService(_firestore).addToBatch(
      batch,
      userId: uid,
      action: 'update',
      entityType: 'user',
      entityId: uid,
      description: 'Updated profile details.',
    );
    await batch.commit();
  }

  Future<void> updateNotificationPreferences({
    required String uid,
    required NotificationPreferences preferences,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'notificationPreferences': preferences.toMap(),
    });
  }

  CollectionReference<UsernameEntry> get usernames => _firestore
      .collection('usernames')
      .withConverter<UsernameEntry>(
        fromFirestore: UsernameEntry.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<UsernameEntry?> getUsername(String username) async {
    final snapshot = await usernames.doc(username).get();
    return snapshot.data();
  }

  Stream<UsernameEntry?> watchUsername(String username) =>
      usernames.doc(username).snapshots().map((snapshot) => snapshot.data());

  CollectionReference<AppSetting> get settings => _firestore
      .collection('settings')
      .withConverter<AppSetting>(
        fromFirestore: AppSetting.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<AppSetting?> getSetting(SettingKey key) async {
    final snapshot = await settings.doc(key.wireValue).get();
    return snapshot.data();
  }

  Stream<List<AppSetting>> watchSettings({int limit = 50}) => settings
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  CollectionReference<ActivityLog> get activityLogs =>
      ActivityLogService(_firestore).collection;

  Future<ActivityLog?> getActivityLog(String activityLogId) async {
    final snapshot = await activityLogs.doc(activityLogId).get();
    return snapshot.data();
  }

  Stream<List<ActivityLog>> watchActivityLogs({
    required String userId,
    int limit = 50,
  }) =>
      ActivityLogService(_firestore).watchRecent(userId: userId, limit: limit);
}
