import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/app_spacing.dart';
import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/requisitions_repository.dart';
import '../../../models/firestore_enums.dart';
import '../requisition_pdf.dart';
import '../requisition_providers.dart';
import '../requisition_values.dart';
import 'requisition_form_screen.dart';

class RequisitionDetailScreen extends ConsumerStatefulWidget {
  const RequisitionDetailScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<RequisitionDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<RequisitionDetailScreen> {
  bool busy = false;

  Future<void> submit(SavedRequisition saved) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!await confirmAction(
            context,
            'Submit requisition?',
            'Submitting locks the draft for review.',
            'Submit',
          ) ||
          !mounted) {
        return;
      }
      final actor = ref.read(staffProvider).requireValue!;
      final commit = ref.read(requisitionsProvider).submit(saved, actor);
      unawaited(
        commit.catchError(
          (Object e) => appMessage(
            'Submission of ${saved.header.requisitionNo} failed. Reopen the draft. $e',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      appMessage('Could not submit the draft. $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export(SavedRequisition saved, bool print) async {
    setState(() => busy = true);
    try {
      if (print) {
        await Printing.layoutPdf(
          name: saved.header.requisitionNo,
          onLayout: (format) => requisitionPdf(saved, format: format),
        );
      } else {
        await Printing.sharePdf(
          bytes: await requisitionPdf(saved),
          filename: '${saved.header.requisitionNo}.pdf',
        );
      }
    } catch (e) {
      appMessage('Could not open the PDF. $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actor = ref.watch(staffProvider).value;
    if (actor == null) {
      return const Scaffold(
        body: AppAsyncState('A staff session is required.'),
      );
    }
    final entry = ref.watch(entryProvider(widget.id)).value;
    final detail = ref.watch(detailProvider(widget.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Requisition details')),
      body: SafeArea(
        child: detail.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () =>
              const AppAsyncState('Loading all line items…', loading: true),
          error: (e, _) => AppAsyncState(
            'Cannot load the complete requisition. $e',
            retry: () => ref.invalidate(detailProvider(widget.id)),
          ),
          data: (saved) {
            if (saved == null) {
              return const AppAsyncState('Requisition unavailable.');
            }
            final h = saved.header;
            final draft =
                h.status == RequisitionStatus.draft &&
                actor.role == UserRole.procurementOfficer;
            final total = saved.lines.fold(
              BigInt.zero,
              (sum, line) => sum + lineAmount(line),
            );
            return ListView(
              padding: AppSpacing.page,
              children: [
                Text(
                  h.requisitionNo,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                AppSpacing.smallGap,
                Wrap(
                  spacing: AppSpacing.small,
                  children: [
                    StatusBadge.requisition(h.status),
                    if (entry?.pending == true) const PendingSyncIcon(),
                  ],
                ),
                AppSpacing.smallGap,
                Text(
                  '${dateLabel(h.createdAt.toDate())} · Prepared by ${h.preparedByName}',
                ),
                Text('Trigger type: ${triggerLabel(h.triggerType)}'),
                if (h.notes.isNotEmpty) Text('Notes: ${h.notes}'),
                AppSpacing.gap,
                for (final line in saved.lines) ...[
                  AppListRow(
                    title: line.itemName,
                    subtitle:
                        '${line.quantityRequested} × ${pesos(line.estimatedUnitPrice)} = ${amountPesos(lineAmount(line))}',
                  ),
                  AppSpacing.smallGap,
                ],
                Text(
                  'Estimated total: ${amountPesos(total)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AppSpacing.gap,
                if (draft) ...[
                  ElevatedButton(
                    onPressed: busy ? null : () => submit(saved),
                    child: const Text('Submit'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  RequisitionFormScreen(original: saved),
                            ),
                          ),
                    child: const Text('Edit draft'),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: busy ? null : () => export(saved, true),
                  icon: const Icon(Icons.print),
                  label: const Text('Print'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => export(saved, false),
                  icon: const Icon(Icons.share),
                  label: const Text('Save/share as PDF'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
