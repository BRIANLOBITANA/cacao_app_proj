import 'package:material_ui/material_ui.dart';

import '../app_spacing.dart';

/// Page controls never fetch images. Only the open action loads one page.
class ScanPageList extends StatelessWidget {
  const ScanPageList({
    super.key,
    required this.count,
    required this.open,
    this.sizeBytes,
    this.move,
    this.remove,
    this.retake,
  });
  final int count;
  final ValueChanged<int> open;
  final int Function(int)? sizeBytes;
  final void Function(int, int)? move;
  final ValueChanged<int>? remove, retake;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < count; i++)
        Wrap(
          spacing: AppSpacing.small,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => open(i),
              icon: const Icon(Icons.image_outlined),
              label: Text(
                sizeBytes == null
                    ? 'Page ${i + 1}'
                    : 'Page ${i + 1} · ${(sizeBytes!(i) / 1000).ceil()} KB',
              ),
            ),
            if (move != null) ...[
              IconButton(
                tooltip: 'Move page ${i + 1} up',
                onPressed: i == 0 ? null : () => move!(i, i - 1),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: 'Move page ${i + 1} down',
                onPressed: i + 1 == count ? null : () => move!(i, i + 1),
                icon: const Icon(Icons.arrow_downward),
              ),
            ],
            if (retake != null)
              IconButton(
                tooltip: 'Retake page ${i + 1}',
                onPressed: () => retake!(i),
                icon: const Icon(Icons.camera_alt_outlined),
              ),
            if (remove != null)
              IconButton(
                tooltip: 'Remove page ${i + 1}',
                onPressed: () => remove!(i),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
    ],
  );
}
