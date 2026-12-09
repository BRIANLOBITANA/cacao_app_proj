import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../data/sample_harvest_forecast.dart';
import '../domain/harvest_forecast_calculator.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key, this.input = sampleHarvestForecast});

  final HarvestForecastInput input;

  @override
  Widget build(BuildContext context) {
    final outlook = calculateHarvestForecast(
      history: input.history,
      referenceMonth: input.referenceMonth,
      annualMonthlyAverageG: input.annualMonthlyAverageG,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Harvest Outlook')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Chip(label: Text('Sample data')),
            const SizedBox(height: 12),
            const Text(
              'Next 3 months',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Text(
              'As of ${_monthLabel(context, input.referenceMonth)}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                if (constraints.maxWidth < 300 * scale) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (final month in outlook) _MonthCard(month: month),
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (final month in outlook)
                        Expanded(child: _MonthCard(month: month)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            if (outlook.any((month) => month.calculatedSupplyG != null))
              _SupplyChart(outlook: outlook),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.month});

  final HarvestForecast month;

  @override
  Widget build(BuildContext context) {
    final weightG = month.calculatedSupplyG;
    final seasonLabel = switch (month.season) {
      HarvestSeason.lean => 'Lean season',
      HarvestSeason.normal => 'Normal season',
      HarvestSeason.peak => 'Peak season',
      null => null,
    };

    return Container(
      key: ValueKey(month.periodMonth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: _panelDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            _monthLabel(context, month.periodMonth),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            weightG == null ? 'Insufficient history' : _kilograms(weightG),
            style: TextStyle(
              fontSize: weightG == null ? 14 : 17,
              fontWeight: FontWeight.w700,
              color: weightG == null
                  ? AppColors.textSecondary
                  : AppColors.accentDark,
            ),
          ),
          if (seasonLabel != null) Text(seasonLabel, style: _detailStyle),
          if (month.isLowConfidence)
            const Text('Low confidence', style: _detailStyle),
        ],
      ),
    );
  }
}

class _SupplyChart extends StatelessWidget {
  const _SupplyChart({required this.outlook});

  final List<HarvestForecast> outlook;

  @override
  Widget build(BuildContext context) {
    final highestG = outlook.fold<int>(
      0,
      (highest, month) => math.max(highest, month.calculatedSupplyG ?? 0),
    );

    // The cards above already expose the chart's values and missing data.
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _panelDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            const Text(
              'Estimated supply (kg)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final month in outlook)
                  Expanded(
                    child: Column(
                      spacing: 6,
                      children: [
                        _SupplyBar(
                          weightG: month.calculatedSupplyG,
                          highestG: highestG,
                        ),
                        Text(
                          _monthLabel(context, month.periodMonth),
                          style: _detailStyle,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplyBar extends StatelessWidget {
  const _SupplyBar({required this.weightG, required this.highestG});

  final int? weightG;
  final int highestG;

  @override
  Widget build(BuildContext context) {
    final weight = weightG;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 110,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: switch (weight) {
            null => const SizedBox.shrink(),
            0 => const SizedBox(
              width: 24,
              height: 3,
              child: ColoredBox(color: AppColors.primary),
            ),
            _ => FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: weight / highestG,
              child: const ColoredBox(color: AppColors.primary),
            ),
          },
        ),
      ),
    );
  }
}

String _monthLabel(BuildContext context, String periodMonth) =>
    MaterialLocalizations.of(context)
        .formatMonthYear(DateTime.parse('$periodMonth-01'));

String _kilograms(int grams) {
  final whole = grams ~/ 1000;
  final fraction = grams % 1000;
  if (fraction == 0) return '$whole kg';
  final decimals = fraction
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$decimals kg';
}

const _detailStyle = TextStyle(fontSize: 12, color: AppColors.textSecondary);

final _panelDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.border),
  boxShadow: const [
    BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2)),
  ],
);
