import 'dart:io';

import 'package:cacao_app_prototype/features/inventory/batch_code.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline device codes persist and daily counters survive restart', (
    tester,
  ) async {
    final root = Directory(
      '${await getDatabasesPath()}/inventory_batch_test_${DateTime.now().microsecondsSinceEpoch}',
    );
    await Directory('${root.path}/requisition_numbering')
        .create(recursive: true);
    var day = DateTime(2026, 12, 10);
    final codes = BatchCodes(databaseDirectory: root.path, clock: () => day);
    try {
      final first = await codes.next();
      final second = await codes.next();
      expect(first, matches(RegExp(r'^FB-261210-[A-Z]1$')));
      expect(second, '${first.substring(0, first.length - 1)}2');
      await codes.close();
      final reopened = BatchCodes(
        databaseDirectory: root.path,
        clock: () => day,
      );
      try {
        final concurrent = await Future.wait([
          reopened.next(),
          reopened.next(),
        ]);
        expect(concurrent.toSet(), {
          '${first.substring(0, first.length - 1)}3',
          '${first.substring(0, first.length - 1)}4',
        });
        day = DateTime(2026, 12, 11);
        expect(await reopened.next(), 'FB-261211-${first.split('-').last[0]}1');
      } finally {
        await reopened.close();
      }
    } finally {
      await codes.close();
      await root.delete(recursive: true);
    }
  });
}
