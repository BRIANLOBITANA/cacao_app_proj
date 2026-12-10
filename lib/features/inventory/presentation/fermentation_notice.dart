import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/fermentation_batch.dart';
import '../../../models/firestore_enums.dart';
import '../inventory_providers.dart';

/// A shared staff reminder. Completing a batch clears it on every open device.
class FermentationNotice extends StatefulWidget {
  const FermentationNotice({super.key});

  @override
  State<FermentationNotice> createState() => _FermentationNoticeState();
}

class _FermentationNoticeState extends State<FermentationNotice> {
  late final sessions = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: sessions,
    builder: (context, session) {
      final user = session.data;
      if (user == null) return const SizedBox.shrink();
      return _StaffBatches(key: ValueKey(user.uid));
    },
  );
}

class _StaffBatches extends ConsumerStatefulWidget {
  const _StaffBatches({super.key});

  @override
  ConsumerState<_StaffBatches> createState() => _StaffBatchesState();
}

class _StaffBatchesState extends ConsumerState<_StaffBatches> {
  late final batches = ref.read(inventoryRepositoryProvider).watchAllBatches();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FermentationBatch>>(
    stream: batches,
    builder: (context, snapshot) =>
        BatchDeadlineNotice(batches: snapshot.data ?? const []),
  );
}

class BatchDeadlineNotice extends StatefulWidget {
  const BatchDeadlineNotice({super.key, required this.batches});
  final List<FermentationBatch> batches;

  @override
  State<BatchDeadlineNotice> createState() => _BatchDeadlineNoticeState();
}

class _BatchDeadlineNoticeState extends State<BatchDeadlineNotice>
    with WidgetsBindingObserver {
  Timer? timer;
  List<FermentationBatch> due = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    updateDeadlines();
  }

  @override
  void didUpdateWidget(BatchDeadlineNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    updateDeadlines();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(updateDeadlines);
  }

  void updateDeadlines() {
    timer?.cancel();
    final now = DateTime.now();
    DateTime? next;
    due = [];
    for (final batch in widget.batches) {
      if (batch.status != FermentationStatus.fermenting) continue;
      final end = batch.endsAt.toDate();
      if (!end.isAfter(now)) {
        due.add(batch);
      } else if (next == null || end.isBefore(next)) {
        next = end;
      }
    }
    if (next != null) {
      timer = Timer(next.difference(now), () => setState(updateDeadlines));
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (due.isEmpty) return const SizedBox.shrink();
    final first = due.first;
    final label = first.boxNumber == null ? first.id : 'Box ${first.boxNumber}';
    final message = due.length == 1
        ? 'Fermentation time reached: $label. Check the batch.'
        : '${due.length} fermentation batches are due. Check Inventory → Fermenting.';
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Semantics(liveRegion: true, child: Text(message)),
        ),
      ),
    );
  }
}
