import '../../models/drying_run.dart';
import '../../models/fermentation_batch.dart';
import '../../models/firestore_enums.dart';
import '../../models/inventory_item.dart';
import '../../models/stock_count.dart';
import 'wet_locations.dart';

enum TodayTaskKind {
  fermentation,
  drying,
  readyFermented,
  readyDried,
  reorder,
  count,
}

class TodayTask {
  const TodayTask(this.id, this.kind, this.label, {this.sourceId});
  final String id;
  final TodayTaskKind kind;
  final String label;
  final String? sourceId;
}

DateTime manilaTime(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 8));

String manilaDayKey(DateTime instant) {
  final day = manilaTime(instant);
  return '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
}

bool _sameManilaDay(DateTime a, DateTime b) =>
    manilaDayKey(a) == manilaDayKey(b);

List<TodayTask> deriveTodayTasks({
  required DateTime now,
  required List<InventoryItem> items,
  required List<FermentationBatch> batches,
  required List<DryingRun> drying,
  required List<StockCount> counts,
  bool countsLoaded = true,
}) {
  final day = manilaTime(now);
  final tasks = <TodayTask>[];
  for (final batch in batches) {
    if (batch.status == FermentationStatus.fermenting &&
        _sameManilaDay(batch.endsAt.toDate(), now)) {
      tasks.add(
        TodayTask(
          'fermentation:${batch.id}',
          TodayTaskKind.fermentation,
          'Move ${fermentationBoxLabel(batch.boxNumber)} to sun drying',
          sourceId: batch.id,
        ),
      );
    }
  }
  for (final run in drying) {
    if (run.status == DryingStatus.drying &&
        _sameManilaDay(
          run.dueAt?.toDate() ??
              run.startedAt.toDate().add(const Duration(days: 7)),
          now,
        )) {
      tasks.add(
        TodayTask(
          'drying:${run.id}',
          TodayTaskKind.drying,
          'Move beans from sun drying to the rack',
          sourceId: run.id,
        ),
      );
    }
  }
  final fermented = items
      .where(
        (i) =>
            i.category == InventoryCategory.bean &&
            i.variant == InventoryVariant.fermented,
      )
      .fold<int>(0, (n, i) => n + i.quantityOnHand);
  final dried = items
      .where(
        (i) =>
            i.category == InventoryCategory.bean &&
            i.variant == InventoryVariant.dried,
      )
      .fold<int>(0, (n, i) => n + i.quantityOnHand);
  if (fermented >= 3000) {
    tasks.add(
      const TodayTask(
        'ready:ft',
        TodayTaskKind.readyFermented,
        'Fermented beans are ready to process',
      ),
    );
  }
  if (dried >= 3000) {
    tasks.add(
      const TodayTask(
        'ready:tb',
        TodayTaskKind.readyDried,
        'Dried beans are ready to process',
      ),
    );
  }
  if (day.weekday == DateTime.monday) {
    tasks.add(
      const TodayTask(
        'reorder',
        TodayTaskKind.reorder,
        'Review stock to reorder',
      ),
    );
  }
  if (items.isNotEmpty && countsLoaded) {
    final currentMonth = DateTime.utc(day.year, day.month);
    final previousMonth = DateTime.utc(day.year, day.month - 1);
    bool completed(DateTime month) {
      final countedIds = counts
          .where((c) {
            final date = manilaTime(c.countedAt.toDate());
            return date.year == month.year && date.month == month.month;
          })
          .map((c) => c.itemId)
          .toSet();
      return items.every((i) => countedIds.contains(i.id));
    }

    final lastDay = DateTime.utc(day.year, day.month + 1, 0).day;
    if (!completed(currentMonth) && !completed(previousMonth)) {
      tasks.add(
        TodayTask(
          'count:${currentMonth.year}-${currentMonth.month}',
          TodayTaskKind.count,
          'Finish the overdue monthly count',
        ),
      );
    } else if (day.day == lastDay && !completed(currentMonth)) {
      tasks.add(
        TodayTask(
          'count:${currentMonth.year}-${currentMonth.month}',
          TodayTaskKind.count,
          'Complete the monthly count',
        ),
      );
    }
  }
  return tasks;
}
