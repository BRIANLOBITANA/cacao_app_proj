import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/staff_session.dart';
import '../../../core/widgets/app_async_state.dart';
import '../requisition_providers.dart';

class RequisitionScanScreen extends ConsumerWidget {
  const RequisitionScanScreen({
    super.key,
    required this.page,
    required String this.scanId,
    required String this.reviewId,
    required String this.requisitionId,
  }) : preview = null;
  const RequisitionScanScreen.preview({
    super.key,
    required this.page,
    required Uint8List this.preview,
  }) : scanId = null,
       reviewId = null,
       requisitionId = null;
  final String? scanId, reviewId, requisitionId;
  final int page;
  final Uint8List? preview;

  Widget _image(Uint8List bytes) => InteractiveViewer(
    maxScale: 8,
    child: Center(
      child: Image.memory(
        bytes,
        fit: BoxFit.contain,
        semanticLabel: 'Scanned page $page',
        errorBuilder: (_, _, _) =>
            const AppAsyncState('This page could not be displayed.'),
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = scanId;
    void retry() => ref.invalidate(scanProvider(id!));
    final unavailable = AppAsyncState(
      'Page unavailable. Reconnect and try again.',
      retry: retry,
    );
    final authorized = ref.watch(staffProvider).value != null;
    return Scaffold(
      appBar: AppBar(title: Text('Page $page')),
      body: SafeArea(
        child: !authorized
            ? const AppAsyncState('A staff session is required.')
            : id == null
            ? _image(preview!)
            : ref
                  .watch(scanProvider(id))
                  .when(
                    loading: () =>
                        const AppAsyncState('Loading page…', loading: true),
                    error: (_, _) => unavailable,
                    data: (scan) {
                      if (scan == null ||
                          scan.requisitionId != requisitionId ||
                          scan.reviewId != reviewId ||
                          scan.page != page) {
                        return unavailable;
                      }
                      try {
                        return _image(base64Decode(scan.dataBase64));
                      } on FormatException {
                        return unavailable;
                      }
                    },
                  ),
      ),
    );
  }
}
