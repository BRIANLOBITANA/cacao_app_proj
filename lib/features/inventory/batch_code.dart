import 'dart:math';

import 'package:sqflite/sqflite.dart';

class BatchCodes {
  BatchCodes({this.databaseDirectory, DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  final String? databaseDirectory;
  final DateTime Function() clock;
  Future<Database>? _database;

  Future<Database> _open() async {
    final root = databaseDirectory ?? await getDatabasesPath();
    return openDatabase(
      '$root/requisition_numbering/sequence.db',
      version: 2,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE device (id INTEGER PRIMARY KEY CHECK (id=1), code TEXT NOT NULL, seq INTEGER NOT NULL)',
        );
        await _createBatchTables(db);
      },
      onUpgrade: (db, old, _) async {
        if (old < 2) await _createBatchTables(db);
      },
    );
  }

  static Future<void> _createBatchTables(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS batch_device (id INTEGER PRIMARY KEY CHECK (id=1), code TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS batch_sequence (day TEXT PRIMARY KEY, seq INTEGER NOT NULL)',
    );
  }

  Future<String> next({DateTime? startedAt}) async {
    final db = await (_database ??= _open());
    return db.transaction((txn) async {
      final stored = await txn.query(
        'batch_device',
        columns: ['code'],
        limit: 1,
      );
      String code;
      if (stored.isNotEmpty) {
        code = stored.single['code'] as String;
      } else {
        // Reuse the requisition device code if it has already been registered.
        final requisition = await txn.query(
          'device',
          columns: ['code'],
          limit: 1,
        );
        code = requisition.isNotEmpty
            ? requisition.single['code'] as String
            : _localCode();
        await txn.insert('batch_device', {'id': 1, 'code': code});
      }
      final day = startedAt ?? clock();
      final key =
          '${day.year.toString().padLeft(4, '0')}${day.month.toString().padLeft(2, '0')}${day.day.toString().padLeft(2, '0')}';
      await txn.rawInsert(
        'INSERT OR IGNORE INTO batch_sequence (day, seq) VALUES (?, 0)',
        [key],
      );
      await txn.rawUpdate(
        'UPDATE batch_sequence SET seq = seq + 1 WHERE day = ?',
        [key],
      );
      final sequence =
          (await txn.query(
                'batch_sequence',
                columns: ['seq'],
                where: 'day = ?',
                whereArgs: [key],
              )).single['seq']
              as int;
      return format(code, day, sequence);
    });
  }

  static String _localCode() {
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final random = Random.secure();
    return List.generate(
      8,
      (_) => letters[random.nextInt(letters.length)],
    ).join();
  }

  static String format(String deviceCode, DateTime day, int count) {
    if (count < 1) throw ArgumentError.value(count, 'count');
    final firstLetter =
        RegExp('[A-Za-z]').firstMatch(deviceCode)?.group(0)?.toUpperCase() ??
        'A';
    final date =
        '${(day.year % 100).toString().padLeft(2, '0')}${day.month.toString().padLeft(2, '0')}${day.day.toString().padLeft(2, '0')}';
    return 'FB-$date-$firstLetter$count';
  }

  Future<void> close() async {
    final db = await _database;
    await db?.close();
    _database = null;
  }
}
