import 'package:material_ui/material_ui.dart';

import '../app_spacing.dart';

class AppAsyncState extends StatelessWidget {
  const AppAsyncState(
    this.message, {
    super.key,
    this.retry,
    this.loading = false,
  });
  final String message;
  final VoidCallback? retry;
  final bool loading;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: AppSpacing.inset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading) ...[
            const CircularProgressIndicator(),
            AppSpacing.smallGap,
          ],
          Text(message, textAlign: TextAlign.center),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
