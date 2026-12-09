import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/activity_log.dart';
import '../models/app_setting.dart';
import '../models/app_user.dart';
import '../models/firestore_enums.dart';
import '../models/username_entry.dart';

class UsersRepository {
  const UsersRepository(this._firestore);

  final FirebaseFirestore _firestore;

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

  CollectionReference<ActivityLog> get activityLogs => _firestore
      .collection('activityLogs')
      .withConverter<ActivityLog>(
        fromFirestore: ActivityLog.fromFirestore,
        toFirestore: (value, _) => value.toFirestore(),
      );

  Future<ActivityLog?> getActivityLog(String activityLogId) async {
    final snapshot = await activityLogs.doc(activityLogId).get();
    return snapshot.data();
  }

  Stream<List<ActivityLog>> watchActivityLogs({int limit = 50}) => activityLogs
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
}
