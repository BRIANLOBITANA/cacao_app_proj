import 'package:sqflite/sqflite.dart';

/// Manual checklist ticks are local to this device and reset each Manila day.
class TodayChecks {
  Future<Database>? _database;

  Future<Database> _open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      '$directory/inventory_today_checks.db',
      version: 1,
      onCreate: (db, _) async => db.execute(
        'CREATE TABLE checks (user_id TEXT NOT NULL, day TEXT NOT NULL, task_id TEXT NOT NULL, PRIMARY KEY (user_id, day, task_id))',
      ),
    );
  }

  Future<Set<String>> forDay(String userId, String day) async {
    final database = await (_database ??= _open());
    final rows = await database.query(
      'checks',
      columns: ['task_id'],
      where: 'user_id = ? AND day = ?',
      whereArgs: [userId, day],
    );
    return rows.map((row) => row['task_id'] as String).toSet();
  }

  Future<void> setDone(
    String userId,
    String day,
    String taskId,
    bool done,
  ) async {
    final database = await (_database ??= _open());
    if (done) {
      await database.insert('checks', {
        'user_id': userId,
        'day': day,
        'task_id': taskId,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await database.delete(
        'checks',
        where: 'user_id = ? AND day = ? AND task_id = ?',
        whereArgs: [userId, day, taskId],
      );
    }
  }
}
