import '../../models/firestore_enums.dart';
import '../../models/stock_movement.dart';
import 'today_tasks.dart';

class StockDay {
  const StockDay(this.day, this.quantity);
  final DateTime day;
  final int quantity;
}

class StockTrend {
  const StockTrend(this.days, this.usedThisWeek);
  final List<StockDay> days;
  final int usedThisWeek;
}

/// Rebuilds end-of-day balances backwards from the live balance. Local Manila
/// calendar days avoid moving a receipt into the wrong day near midnight.
StockTrend buildStockTrend({
  required int currentQuantity,
  required List<StockMovement> movements,
  required DateTime now,
}) {
  final today = manilaTime(now);
  final todayDay = DateTime.utc(today.year, today.month, today.day);
  final firstDay = todayDay.subtract(const Duration(days: 29));
  final monday = todayDay.subtract(Duration(days: todayDay.weekday - 1));
  final changes = <DateTime, int>{};
  var used = 0;
  for (final movement in movements) {
    final local = manilaTime(movement.createdAt.toDate());
    final day = DateTime.utc(local.year, local.month, local.day);
    final signed = movement.type == StockMovementType.stockIn
        ? movement.quantity
        : -movement.quantity;
    changes.update(day, (value) => value + signed, ifAbsent: () => signed);
    if (!day.isBefore(monday) &&
        !day.isAfter(todayDay) &&
        movement.type == StockMovementType.stockOut &&
        movement.stockCountId == null &&
        movement.reversalOf == null) {
      used += movement.quantity;
    }
  }
  var balance = currentQuantity;
  final days = <StockDay>[];
  for (var i = 0; i < 30; i++) {
    final day = todayDay.subtract(Duration(days: i));
    if (day.isBefore(firstDay)) break;
    days.add(StockDay(day, balance));
    balance -= changes[day] ?? 0;
  }
  return StockTrend(days.reversed.toList(), used);
}
