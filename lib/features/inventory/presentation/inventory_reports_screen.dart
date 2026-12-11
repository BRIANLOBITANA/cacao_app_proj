import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/staff_session.dart';
import '../inventory_reports.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

class InventoryReportsScreen extends ConsumerStatefulWidget {
  const InventoryReportsScreen({super.key});

  @override
  ConsumerState<InventoryReportsScreen> createState() =>
      _InventoryReportsScreenState();
}

class _InventoryReportsScreenState
    extends ConsumerState<InventoryReportsScreen> {
  final now = DateTime.now();
  late DateTime month = DateTime(now.year, now.month);
  late DateTime asOf = DateTime(now.year, now.month, now.day);
  late DateTime from = DateTime(now.year, now.month, 1);
  late DateTime to = DateTime(now.year, now.month, now.day);
  InventoryReportKind? busy;

  Future<void> _pick(InventoryReportKind kind) async {
    if (kind == InventoryReportKind.monthlyCount) {
      final chosen = await showDatePicker(
        context: context,
        initialDate: month,
        firstDate: DateTime(2020),
        lastDate: now,
      );
      if (chosen != null) {
        setState(() => month = DateTime(chosen.year, chosen.month));
      }
      return;
    }
    if (kind == InventoryReportKind.stockSummary) {
      final chosen = await showDatePicker(
        context: context,
        initialDate: asOf,
        firstDate: DateTime(2020),
        lastDate: now,
      );
      if (chosen != null) setState(() => asOf = chosen);
      return;
    }
    final chosen = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: DateTimeRange(start: from, end: to),
    );
    if (chosen != null) {
      setState(() {
        from = chosen.start;
        to = chosen.end;
      });
    }
  }

  Future<void> _export(InventoryReportKind kind, bool pdf) async {
    if (busy != null) return;
    setState(() => busy = kind);
    try {
      final db = ref.read(firestoreProvider);
      final report = await InventoryReportLoader(db)
          .load(
            kind,
            kind == InventoryReportKind.monthlyCount
                ? month
                : kind == InventoryReportKind.stockSummary
                ? asOf
                : from,
            kind == InventoryReportKind.monthlyCount
                ? month
                : kind == InventoryReportKind.stockSummary
                ? asOf
                : to,
          )
          .timeout(const Duration(seconds: 60));
      if (!mounted) return;
      final business =
          ref.read(staffProvider).value?.displayCoOpName ?? 'Cacao Cooperative';
      final bytes = pdf
          ? await inventoryReportPdf(report, business)
          : inventoryReportExcel(report);
      if (bytes.isEmpty) throw StateError('The report file is empty.');
      if (!mounted) return;
      final extension = pdf ? 'pdf' : 'xlsx';
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance
          .share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  name: 'inventory_${kind.name}_${reportDay(to)}.$extension',
                  mimeType: pdf ? 'application/pdf' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                ),
              ],
              sharePositionOrigin: box == null
                  ? null
                  : box.localToGlobal(Offset.zero) & box.size,
            ),
          )
          .timeout(const Duration(seconds: 30));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Report ready to share.')));
      }
    } catch (error, stack) {
      debugPrint(
        'Inventory export ${kind.name} failed: ${error is FirebaseException ? error.code : error.runtimeType}: $error\n$stack',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't export the report. Check your connection and try again.",
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Export reports')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final kind in InventoryReportKind.values)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(switch (kind) {
                      InventoryReportKind.monthlyCount =>
                        'Monthly count report',
                      InventoryReportKind.stockSummary =>
                        'Stock summary as of a date',
                      InventoryReportKind.receivingDiscrepancies =>
                        'Receiving discrepancies',
                    }, style: Theme.of(context).textTheme.titleMedium),
                    TextButton.icon(
                      onPressed: busy == null ? () => _pick(kind) : null,
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        kind == InventoryReportKind.monthlyCount
                            ? '${month.year}-${month.month.toString().padLeft(2, '0')}'
                            : kind == InventoryReportKind.stockSummary
                            ? reportDay(asOf)
                            : '${reportDay(from)} to ${reportDay(to)}',
                      ),
                    ),
                    if (busy == kind) const LinearProgressIndicator(),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: busy == null
                                ? () => _export(kind, true)
                                : null,
                            child: const Text('PDF'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: busy == null
                                ? () => _export(kind, false)
                                : null,
                            child: const Text('Excel'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
