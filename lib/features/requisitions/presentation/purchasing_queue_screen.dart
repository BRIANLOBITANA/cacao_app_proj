import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/firestore_enums.dart';
import '../requisition_providers.dart';
import '../requisition_values.dart';
import 'requisition_purchasing_screen.dart';

class PurchasingQueueScreen extends ConsumerStatefulWidget {
  const PurchasingQueueScreen({super.key});

  @override
  ConsumerState<PurchasingQueueScreen> createState() => _PurchasingQueueState();
}

class _PurchasingQueueState extends ConsumerState<PurchasingQueueScreen> {
  RequisitionStatus status = RequisitionStatus.approved;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(staffProvider).value == null) {
      return const Scaffold(
        body: AppAsyncState('A staff session is required.'),
      );
    }
    final rows = ref.watch(listProvider(status));
    return Scaffold(
      appBar: AppBar(title: const Text('Purchasing')),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Choose a request to continue its purchase.'),
              AppSpacing.smallGap,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final choice in const [
                      (RequisitionStatus.approved, 'To purchase'),
                      (RequisitionStatus.purchased, 'Awaiting completion'),
                      (RequisitionStatus.reconciled, 'Completed'),
                    ]) ...[
                      ChoiceChip(
                        label: Text(choice.$2),
                        selected: status == choice.$1,
                        onSelected: (_) => setState(() => status = choice.$1),
                      ),
                      AppSpacing.smallGap,
                    ],
                  ],
                ),
              ),
              AppSpacing.smallGap,
              Expanded(
                child: rows.when(
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const AppAsyncState('Loading purchases…', loading: true),
                  error: (error, _) => AppAsyncState(
                    isRequisitionListPreconditionError(error)
                        ? 'The purchasing list needs its database index. Ask an administrator to check it.'
                        : 'Could not load purchases. $error',
                    retry: () => ref.invalidate(listProvider(status)),
                  ),
                  data: (entries) => entries.isEmpty
                      ? AppAsyncState(switch (status) {
                          RequisitionStatus.approved =>
                            'No requests are ready to purchase.',
                          RequisitionStatus.purchased => 'No purchases are awaiting delivery or cash settlement.',
                          _ => 'No completed purchases yet.',
                        })
                      : ListView.separated(
                          itemCount: entries.length,
                          separatorBuilder: (_, _) => AppSpacing.smallGap,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            final request = entry.requisition;
                            return AppListRow(
                              title: request.requisitionNo,
                              subtitle:
                                  '${dateLabel(request.createdAt.toDate())} · ${request.preparedByName}',
                              footer: Wrap(
                                spacing: AppSpacing.small,
                                children: [
                                  StatusBadge.requisition(request.status),
                                  if (entry.pending) const PendingSyncIcon(),
                                ],
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RequisitionPurchasingScreen(request.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
