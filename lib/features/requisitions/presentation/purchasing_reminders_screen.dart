import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/record_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/staff_session.dart';
import '../../../core/weights.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../data/weekly_purchasing.dart';
import '../../../models/firestore_enums.dart';
import '../purchasing_planning_providers.dart';
import '../requisition_providers.dart';
import 'requisition_detail_screen.dart';
import 'requisition_form_screen.dart';

class PurchasingRemindersScreen extends ConsumerWidget {
  const PurchasingRemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeks = ref.watch(weeklyPurchaseReminderProvider);
    final stockpiles = ref.watch(stockpileAlertsProvider);
    final refresh = ref.watch(purchasingPlanningRefreshProvider);
    final actor = ref.watch(staffProvider).value;
    final canCreate =
        actor?.role == UserRole.procurementOfficer &&
        ref.watch(deviceReadyProvider).hasValue;

    Widget draftAction(
      RequisitionTriggerType type,
      String sourceId,
      String? requisitionId, {
      bool available = true,
    }) {
      if (requisitionId != null) {
        return TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RequisitionDetailScreen(requisitionId),
            ),
          ),
          child: Text(requisitionId),
        );
      }
      if (!canCreate || !available) return const SizedBox.shrink();
      return TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RequisitionFormScreen(
              initialTrigger: type,
              triggerSourceId: sourceId,
            ),
          ),
        ),
        child: const Text('Prepare draft'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        actionsIconTheme: const IconThemeData(color: AppColors.onAppBar),
        title: const Text('Purchasing reminders'),
        actions: [
          IconButton(
            tooltip: 'Refresh purchasing reminders',
            onPressed: refresh.isLoading
                ? null
                : () => ref.invalidate(purchasingPlanningRefreshProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: recordPagePadding,
        children: [
          if (refresh.hasError)
            AppAsyncState(
              'Could not refresh purchasing reminders.',
              retry: () => ref.invalidate(purchasingPlanningRefreshProvider),
            ),
          const _ReminderHeading(
            Icons.calendar_today_outlined,
            'Weekly purchasing',
          ),
          weeks.when(
            loading: () =>
                const AppAsyncState('Loading weekly reminder…', loading: true),
            error: (_, _) => AppAsyncState(
              'Could not load the weekly reminder.',
              retry: () => ref.invalidate(weeklyPurchaseReminderProvider),
            ),
            data: (week) => week == null
                ? const RecordCard(
                    title: 'Weekly purchasing',
                    subtitle: Text('Due Mondays at 9 AM Manila time.'),
                  )
                : RecordCard(
                    title:
                        'Week of ${displayDate(manilaCalendarTime(week.weekStart))}',
                    body: draftAction(
                      RequisitionTriggerType.weeklySchedule,
                      week.id,
                      week.requisitionId,
                      available:
                          week.weekStart == purchasingWeek(DateTime.now()),
                    ),
                  ),
          ),
          sectionGap,
          const _ReminderHeading(
            Icons.inventory_2_outlined,
            'Lean-season stockpile',
          ),
          stockpiles.when(
            loading: () =>
                const AppAsyncState('Loading stockpile alerts…', loading: true),
            error: (_, _) => AppAsyncState(
              'Could not load stockpile alerts.',
              retry: () => ref.invalidate(stockpileAlertsProvider),
            ),
            data: (alerts) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (alerts.isEmpty)
                  const EmptyState(
                    message: 'No stockpile alerts',
                    detail: 'Stockpile levels are on track.',
                    icon: Icons.check_circle_outline,
                  ),
                for (final alert in alerts)
                  RecordCard(
                    title: alert.message,
                    body: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${formatKg(alert.shortfallG)} kg shortfall · ${alert.status.wireValue}',
                        ),
                        Wrap(
                          children: [
                            draftAction(
                              RequisitionTriggerType.leanSeasonStockpile,
                              alert.forecastId,
                              alert.requisitionId,
                              available:
                                  alert.status != StockpileAlertStatus.resolved,
                            ),
                            if (actor != null &&
                                alert.status != StockpileAlertStatus.resolved)
                              TextButton(
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(planningForecastsProvider)
                                        .updateStockpileAlert(alert, actor.uid);
                                  } catch (_) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not update the alert.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  alert.status == StockpileAlertStatus.active
                                      ? 'Acknowledge'
                                      : 'Resolve',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderHeading extends StatelessWidget {
  const _ReminderHeading(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(label, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
