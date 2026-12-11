import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../inventory_detail_data.dart';
import '../inventory_palette.dart';

String _amount(int quantity, String unit) => unit == 'kg'
    ? '${(quantity / 1000).toStringAsFixed(2)} kg'
    : '$quantity pcs';

class StockTrendChart extends StatelessWidget {
  const StockTrendChart({
    super.key,
    required this.trend,
    required this.reorderPoint,
    required this.unit,
  });
  final StockTrend trend;
  final int reorderPoint;
  final String unit;

  @override
  Widget build(BuildContext context) {
    if (trend.days.isEmpty) return const Text('No stock trend yet.');
    final palette = InventoryPalette.of(context);
    final divisor = unit == 'kg' ? 1000.0 : 1.0;
    final highest = math.max(
      reorderPoint,
      trend.days.map((point) => point.quantity).reduce(math.max),
    );
    final points = [
      for (var i = 0; i < trend.days.length; i++)
        FlSpot(i.toDouble(), trend.days[i].quantity / divisor),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Last 30 days', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: LineChart(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            LineChartData(
              minX: 0,
              maxX: math.max(1, points.length - 1).toDouble(),
              minY: 0,
              maxY: math.max(1, highest / divisor * 1.2),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: reorderPoint / divisor,
                    color: Theme.of(context).colorScheme.error,
                    strokeWidth: 1,
                    dashArray: const [5, 5],
                  ),
                ],
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => [
                    for (final spot in spots)
                      LineTooltipItem(
                        '${trend.days[spot.x.round()].day.month}/${trend.days[spot.x.round()].day.day}\n${_amount(trend.days[spot.x.round()].quantity, unit)}',
                        const TextStyle(color: Colors.white),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: points,
                  isCurved: true,
                  barWidth: 3,
                  color: palette.cacao,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        palette.cacao.withValues(alpha: .24),
                        palette.cacao.withValues(alpha: .02),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('Used this week: ${_amount(trend.usedThisWeek, unit)}'),
        Text(
          'Dashed line: reorder point',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class WeightStage {
  const WeightStage(this.label, this.grams);
  final String label;
  final int grams;
}

class WeightStagesChart extends StatelessWidget {
  const WeightStagesChart({super.key, required this.stages});
  final List<WeightStage> stages;

  @override
  Widget build(BuildContext context) {
    final palette = InventoryPalette.of(context);
    final maximum = stages.map((stage) => stage.grams).fold<int>(0, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weight stages', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SizedBox(
          height: 185,
          child: BarChart(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            BarChartData(
              minY: 0,
              maxY: math.max(1, maximum / 1000 * 1.25),
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              barGroups: [
                for (var i = 0; i < stages.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: stages[i].grams / 1000,
                        width: 42,
                        color: i == 0
                            ? palette.cacao
                            : i == 1
                            ? palette.sun
                            : palette.leaf,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(7),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        for (var i = 0; i < stages.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              '${stages[i].label}: ${(stages[i].grams / 1000).toStringAsFixed(2)} kg'
              '${i == 0 ? '' : ' · ${((stages[i - 1].grams - stages[i].grams) / 1000).toStringAsFixed(2)} kg loss'}',
            ),
          ),
      ],
    );
  }
}
