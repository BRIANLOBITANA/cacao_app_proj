import 'dart:math';

import 'package:sqflite/sqflite.dart';

import 'requisition_values.dart';

typedef ClaimCode = Future<bool> Function(String);

class RequisitionNumbers {
  RequisitionNumbers(
    this.claim, {
    this.databaseDirectory,
    String Function()? candidate,
    DateTime Function()? clock,
  }) : candidate = candidate ?? _randomCode,
       clock = clock ?? DateTime.now;
  final ClaimCode claim;
  final String? databaseDirectory;
  final String Function() candidate;
  final DateTime Function() clock;
  Future<Database>? _database;

  static String _randomCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    return List.generate(
      8,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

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

  Future<String> _ensure(Transaction txn) async {
    final saved = await txn.query('device', columns: ['code'], limit: 1);
    if (saved.isNotEmpty) return saved.single['code'] as String;
    final code = await reserveCode(claim, candidate);
    await txn.insert('device', {'id': 1, 'code': code, 'seq': 0});
    return code;
  }

  static Future<String> reserveCode(
    ClaimCode claim,
    String Function() candidate,
  ) async {
    while (true) {
      final code = candidate();
      if (await claim(code)) return code;
    }
  }

  Future<String> prepare() async {
    final db = await (_database ??= _open());
    return db.transaction(_ensure);
  }

  Future<String> next() async {
    final db = await (_database ??= _open());
    return db.transaction((txn) async {
      final code = await _ensure(txn);
      await txn.rawUpdate('UPDATE device SET seq = seq + 1 WHERE id = 1');
      final seq =
          (await txn.query('device', columns: ['seq'])).single['seq'] as int;
      return format(code, clock(), seq);
    });
  }

  static String format(String code, DateTime day, int sequence) =>
      'REQ-$code-${dateLabel(day).replaceAll('-', '')}-${sequence.toString().padLeft(4, '0')}';

  Future<void> close() async {
    final db = await _database;
    await db?.close();
    _database = null;
  }
}
