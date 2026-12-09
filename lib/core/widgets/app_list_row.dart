import 'package:material_ui/material_ui.dart';

import '../app_spacing.dart';

class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.footer,
    this.onTap,
  });
  final String title, subtitle;
  final Widget? footer;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: AppSpacing.inset,
      onTap: onTap,
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle),
          if (footer != null) ...[AppSpacing.smallGap, footer!],
        ],
      ),
    ),
  );
}
