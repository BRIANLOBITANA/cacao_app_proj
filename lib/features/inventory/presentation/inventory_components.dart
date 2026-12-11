import 'dart:math' as math;
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../inventory_palette.dart';

void inventorySuccessHaptic() {
  unawaited(_inventorySuccessHaptic());
}

Future<void> _inventorySuccessHaptic() async {
  try {
    await HapticFeedback.lightImpact();
  } catch (error) {
    debugPrint('Inventory haptic unavailable: $error');
  }
}

enum StockStatus { ok, low, out }

StockStatus stockStatus(int quantity, int reorderPoint) => quantity <= 0
    ? StockStatus.out
    : quantity <= reorderPoint
    ? StockStatus.low
    : StockStatus.ok;

Color _statusColor(BuildContext context, StockStatus value) {
  if (Theme.of(context).brightness == Brightness.dark) {
    final palette = InventoryPalette.of(context);
    return switch (value) {
      StockStatus.ok => palette.leaf,
      StockStatus.low => palette.sun,
      StockStatus.out => Theme.of(context).colorScheme.error,
    };
  }
  return switch (value) {
    StockStatus.ok => AppColors.success,
    StockStatus.low => AppColors.warning,
    StockStatus.out => AppColors.alert,
  };
}

String _statusLabel(StockStatus value) => switch (value) {
  StockStatus.ok => 'OK',
  StockStatus.low => 'Low',
  StockStatus.out => 'Out',
};

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final StockStatus status;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Stock ${_statusLabel(status)}',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _statusColor(context, status)),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: _statusColor(context, status),
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class StockGauge extends StatelessWidget {
  const StockGauge({
    super.key,
    required this.quantity,
    required this.reorderPoint,
    required this.unit,
    this.large = false,
  });
  final int quantity, reorderPoint;
  final String unit;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final status = stockStatus(quantity, reorderPoint);
    final current = unit == 'kg' ? quantity / 1000 : quantity;
    final amount = unit == 'kg' ? current.toStringAsFixed(2) : '$quantity';
    final level = reorderPoint == 0
        ? (quantity > 0 ? 1.0 : 0.0)
        : (quantity / reorderPoint).clamp(0.0, 1.0);
    return Semantics(
      label:
          '$amount $unit, ${_statusLabel(status)}, reorder point ${unit == 'kg' ? (reorderPoint / 1000).toStringAsFixed(2) : reorderPoint} $unit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$amount $unit',
                  style: large
                      ? Theme.of(context).textTheme.headlineMedium
                      : Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: level),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            builder: (context, value, child) => LinearProgressIndicator(
              value: value,
              minHeight: large ? 12 : 8,
              color: _statusColor(context, status),
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Reorder point: ${unit == 'kg' ? (reorderPoint / 1000).toStringAsFixed(2) : reorderPoint} $unit',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

enum InventoryKind {
  beans,
  tablea,
  packaging,
  stickers,
  fermentation,
  sunDrying,
  rack,
  rain,
}

class InventoryKindIcon extends StatelessWidget {
  const InventoryKindIcon({super.key, required this.kind, this.size = 24});
  final InventoryKind kind;
  final double size;
  @override
  Widget build(BuildContext context) {
    final palette = InventoryPalette.of(context);
    if (kind == InventoryKind.beans) {
      return CustomPaint(
        size: Size.square(size),
        painter: _CacaoPodPainter(palette.cacao),
      );
    }
    final icon = switch (kind) {
      InventoryKind.tablea => Icons.grid_view_rounded,
      InventoryKind.packaging => Icons.inventory_2_outlined,
      InventoryKind.stickers => Icons.label_outline,
      InventoryKind.fermentation => Icons.all_inbox_outlined,
      InventoryKind.sunDrying => Icons.wb_sunny_outlined,
      InventoryKind.rack => Icons.shelves,
      InventoryKind.rain => Icons.cloud_outlined,
      InventoryKind.beans => Icons.circle,
    };
    final color = switch (kind) {
      InventoryKind.sunDrying => palette.sun,
      InventoryKind.rain => palette.rain,
      _ => palette.cacao,
    };
    return Icon(icon, size: size, color: color);
  }
}

class _CacaoPodPainter extends CustomPainter {
  const _CacaoPodPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final pod = Path()
      ..moveTo(size.width * .50, size.height * .08)
      ..cubicTo(
        size.width * .95,
        size.height * .20,
        size.width * .95,
        size.height * .72,
        size.width * .50,
        size.height * .92,
      )
      ..cubicTo(
        size.width * .05,
        size.height * .72,
        size.width * .05,
        size.height * .20,
        size.width * .50,
        size.height * .08,
      );
    canvas.drawPath(pod, paint);
    for (final x in [.34, .50, .66]) {
      canvas.drawLine(
        Offset(size.width * .50, size.height * .13),
        Offset(size.width * x, size.height * .85),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CacaoPodPainter oldDelegate) =>
      oldDelegate.color != color;
}

class BatchTag extends StatelessWidget {
  const BatchTag({super.key, required this.code});
  final String code;
  @override
  Widget build(BuildContext context) {
    final isFt = code == 'FT' || code.startsWith('FT-');
    final palette = InventoryPalette.of(context);
    final color = isFt ? palette.ft : palette.tb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        code,
        style: TextStyle(
          color: isFt && Theme.of(context).brightness == Brightness.light
              ? Colors.white
              : Colors.black87,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

enum BeanStage { fermentation, drying, rack }

class StageTracker extends StatelessWidget {
  const StageTracker({
    super.key,
    required this.stage,
    required this.startedAt,
    required this.dueAt,
    this.rainExtensionDays = 0,
    this.now,
  });
  final BeanStage stage;
  final DateTime startedAt, dueAt;
  final int rainExtensionDays;
  final DateTime? now;
  @override
  Widget build(BuildContext context) {
    final current = now ?? DateTime.now();
    final day = math.max(1, current.difference(startedAt).inDays + 1);
    final total = math.max(1, dueAt.difference(startedAt).inDays);
    final overdue = current.isAfter(dueAt)
        ? current.difference(dueAt).inDays + 1
        : 0;
    final palette = InventoryPalette.of(context);
    const labels = ['Fermentation', 'Sun drying', 'Fermented Beans Rack'];
    const kinds = [
      InventoryKind.fermentation,
      InventoryKind.sunDrying,
      InventoryKind.rack,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Column(
                  children: [
                    InventoryKindIcon(kind: kinds[i]),
                    Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: i == stage.index
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: i == stage.index
                            ? palette.cacao
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (stage.index + 1) / 3),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          builder: (context, value, _) => LinearProgressIndicator(
            value: value,
            color: palette.cacao,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          overdue > 0 ? 'Overdue by $overdue days' : 'Day $day of $total',
          style: TextStyle(
            color: overdue > 0
                ? AppColors.warning
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (rainExtensionDays > 0)
          Row(
            children: [
              const InventoryKindIcon(kind: InventoryKind.rain, size: 18),
              const SizedBox(width: 4),
              Text('+$rainExtensionDays days for rain'),
            ],
          ),
      ],
    );
  }
}

class SummaryTile extends StatelessWidget {
  const SummaryTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
    this.detail,
  });
  final IconData icon;
  final String value, label;
  final VoidCallback onTap;
  final Widget? detail;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: InventoryPalette.of(context).cacao),
                if (detail != null)
                  detail!
                else if (int.tryParse(value) case final number?)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: number.toDouble()),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    builder: (context, shown, _) => Text(
                      '${shown.round()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  )
                else
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.accent,
  });
  final IconData icon;
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Color? accent;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: accent ?? InventoryPalette.of(context).cacao),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(subtitle),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected
                    ? InventoryPalette.of(context).leaf
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.unit = 'pcs',
    this.maximum,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final String unit;
  final int? maximum;
  Future<void> _type(BuildContext context) async {
    var typed = '$value';
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Enter $unit'),
        content: TextFormField(
          initialValue: typed,
          onChanged: (value) => typed = value,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Quantity ($unit)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, int.tryParse(typed)),
            child: const Text('Use'),
          ),
        ],
      ),
    );
    if (result != null &&
        result >= 0 &&
        (maximum == null || result <= maximum!)) {
      onChanged(result);
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        onPressed: value > 0 ? () => onChanged(value - 1) : null,
        tooltip: 'Decrease',
        icon: const Icon(Icons.remove),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
      Expanded(
        child: TextButton(
          onPressed: () => _type(context),
          child: Text(
            '$value $unit',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
      ),
      IconButton(
        onPressed: maximum == null || value < maximum!
            ? () => onChanged(value + 1)
            : null,
        tooltip: 'Increase',
        icon: const Icon(Icons.add),
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      ),
    ],
  );
}

class PreviewEntry {
  const PreviewEntry(
    this.name,
    this.use,
    this.remaining, {
    this.unit = 'pcs',
    required this.status,
  });
  final String name, unit;
  final int use, remaining;
  final StockStatus status;
}

class PreviewList extends StatelessWidget {
  const PreviewList({super.key, required this.entries});
  final List<PreviewEntry> entries;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.inventory_2_outlined,
            color: InventoryPalette.of(context).cacao,
          ),
          title: Text(entry.name),
          subtitle: Text(
            '${entry.use} ${entry.unit} will be used → ${entry.remaining} ${entry.unit} will be left',
          ),
          trailing: StatusChip(status: entry.status),
        ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.inventory_2_outlined,
  });
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: InventoryPalette.of(context).cacao),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    ),
  );
}

class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key, this.lines = 3});
  final int lines;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < lines; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
    ],
  );
}

class InventoryLoading extends StatelessWidget {
  const InventoryLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(16),
    child: SkeletonLoader(lines: 4),
  );
}

class InventoryReveal extends StatelessWidget {
  const InventoryReveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final milliseconds = 170 + (index.clamp(0, 4) * 25);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: milliseconds),
      curve: Curves.easeOutCubic,
      builder: (context, value, content) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: content,
        ),
      ),
      child: child,
    );
  }
}
