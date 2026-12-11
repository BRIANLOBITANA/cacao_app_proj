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
import 'requisition_detail_screen.dart';
import 'requisition_form_screen.dart';
import 'purchasing_reminders_screen.dart';

class RequisitionListScreen extends ConsumerStatefulWidget {
  const RequisitionListScreen({super.key, this.initialStatus});

  final RequisitionStatus? initialStatus;
  @override
  ConsumerState<RequisitionListScreen> createState() => _ListState();
}

class _ListState extends ConsumerState<RequisitionListScreen> {
  late RequisitionStatus? status = widget.initialStatus;
  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(staffProvider).value;
    if (actor == null) {
      return const Scaffold(
        body: AppAsyncState('A staff session is required.'),
      );
    }
    final rows = ref.watch(listProvider(status));
    final canCreate = actor.role == UserRole.procurementOfficer;
    final ready = canCreate ? ref.watch(deviceReadyProvider) : null;
    void create({RequisitionTriggerType? trigger}) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RequisitionFormScreen(initialTrigger: trigger),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Requisitions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.event_note_outlined),
            tooltip: 'Purchasing reminders',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PurchasingRemindersScreen(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.page,
          child: Column(
            children: [
              const Text(
                'Create a request, send it for review, then follow its progress here.',
              ),
              AppSpacing.smallGap,
              DropdownButtonFormField<RequisitionStatus?>(
                initialValue: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status'),
                hint: const Text('All statuses'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('All statuses'),
                  ),
                  for (final value in RequisitionStatus.values)
                    DropdownMenuItem(
                      value: value,
                      child: Text(statusLabel(value)),
                    ),
                ],
                onChanged: (value) => setState(() => status = value),
              ),
              if (ready?.hasError == true)
                AppAsyncState(
                  'Connect once to register this device for offline numbering.',
                  retry: () => ref.invalidate(deviceReadyProvider),
                ),
              AppSpacing.smallGap,
              Expanded(
                child: rows.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const AppAsyncState(
                    'Loading requisitions…',
                    loading: true,
                  ),
                  error: (e, _) => AppAsyncState(
                    status != null && isRequisitionListPreconditionError(e)
                        ? 'This status filter is unavailable. Ask an administrator to check the requisition index, then try again.'
                        : 'Could not load requisitions. $e',
                    retry: () => ref.invalidate(listProvider(status)),
                  ),
                  data: (entries) => entries.isEmpty
                      ? const AppAsyncState('No requisitions for this status.')
                      : ListView.separated(
                          itemCount: entries.length,
                          separatorBuilder: (_, _) => AppSpacing.smallGap,
                          itemBuilder: (_, i) {
                            final entry = entries[i];
                            final req = entry.requisition;
                            return AppListRow(
                              title: req.requisitionNo,
                              subtitle:
                                  '${dateLabel(req.createdAt.toDate())} · ${req.preparedByName}',
                              footer: Wrap(
                                spacing: AppSpacing.small,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  StatusBadge.requisition(req.status),
                                  if (entry.pending) const PendingSyncIcon(),
                                ],
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RequisitionDetailScreen(req.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
              if (canCreate)
                Wrap(
                  spacing: AppSpacing.small,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Create requisition'),
                      onPressed: ready?.hasValue == true ? create : null,
                    ),
                    OutlinedButton(
                      onPressed: ready?.hasValue == true
                          ? () => create(
                              trigger: RequisitionTriggerType.urgentRequest,
                            )
                          : null,
                      child: const Text('Urgent request'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
