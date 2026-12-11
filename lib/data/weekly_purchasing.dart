import 'package:cloud_firestore/cloud_firestore.dart';

DateTime manilaCalendarTime(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 8));

DateTime purchasingWeek(DateTime instant) {
  final local = manilaCalendarTime(instant);
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).subtract(Duration(days: local.weekday - DateTime.monday, hours: 8));
}

typedef WeeklyPurchaseReminder = ({
  String id,
  DateTime weekStart,
  String? requisitionId,
});

class WeeklyPurchasing {
  const WeeklyPurchasing(this.firestore);

  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _reminders =>
      firestore.collection('weeklyPurchaseReminders');

  Stream<WeeklyPurchaseReminder?> watchLatest() => _reminders
      .orderBy('weekStart', descending: true)
      .limit(1)
      .snapshots()
      .map((snapshot) {
        final doc = snapshot.docs.firstOrNull;
        if (doc == null) return null;
        final data = doc.data();
        return (
          id: doc.id,
          weekStart: (data['weekStart'] as Timestamp).toDate(),
          requisitionId: data['requisitionId'] as String?,
        );
      });

  Future<void> refresh(DateTime now) async {
    final week = purchasingWeek(now);
    if (now.isBefore(week.add(const Duration(hours: 9)))) {
      return;
    }
    final ref = _reminders.doc('week-${week.millisecondsSinceEpoch}');
    await firestore.runTransaction((transaction) async {
      if ((await transaction.get(ref)).exists) return;
      transaction.set(ref, {
        'weekStart': Timestamp.fromDate(week),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
