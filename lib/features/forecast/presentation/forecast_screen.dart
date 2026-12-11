import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/forecasting_repository.dart';
import '../../../data/users_repository.dart';
import '../../../models/app_user.dart';
import '../../../models/firestore_enums.dart';
import '../../../models/forecast.dart';
import '../../../models/harvest_record.dart';
import '../domain/harvest_forecast_calculator.dart';
import 'edit_planning_demand_dialog.dart';
import 'edit_prediction_dialog.dart';
import 'harvest_record_entry_screen.dart';

ForecastingRepository get _repository =>
    ForecastingRepository(FirebaseFirestore.instance);

Future<List<HarvestRecord>> _loadHarvestHistory() async =>
    _repository.getHarvestHistory();

Future<Forecast?> _loadStoredForecast(String month) async =>
    _repository.getForecast(month);

Future<AppUser?> _loadStaffProfile() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  return UsersRepository(FirebaseFirestore.instance).getUser(uid);
}

Future<ForecastBaselineUpdate> _saveCalculated(String month, int grams) async =>
    _repository.saveCalculatedForecast(
      periodMonth: month,
      calculatedSupplyG: grams,
    );

Future<void> _saveManual(String month, int grams, String? note) async =>
    _repository.setManualForecastPrediction(
      periodMonth: month,
      predictedSupplyG: grams,
      adjustmentNote: note,
    );

Future<void> _savePlanningDemand(
  String month,
  int grams,
  SeasonType season,
) async {
  await _repository.setPlanningDemand(month, grams, season);
}

Widget _buildRecordEntry(BuildContext context) =>
    const HarvestRecordEntryScreen();

class ForecastScreen extends StatefulWidget {
  const ForecastScreen({
    super.key,
    this.loadHistory = _loadHarvestHistory,
    this.loadStoredForecast = _loadStoredForecast,
    this.loadStaffProfile = _loadStaffProfile,
    this.saveCalculated = _saveCalculated,
    this.saveManual = _saveManual,
    this.savePlanningDemand = _savePlanningDemand,
    this.now = DateTime.now,
    this.recordEntryBuilder = _buildRecordEntry,
  });

  final Future<List<HarvestRecord>> Function() loadHistory;
  final Future<Forecast?> Function(String month) loadStoredForecast;
  final Future<AppUser?> Function() loadStaffProfile;
  final Future<ForecastBaselineUpdate> Function(String month, int grams)
  saveCalculated;
  final Future<void> Function(String month, int grams, String? note) saveManual;
  final Future<void> Function(String month, int grams, SeasonType season)
  savePlanningDemand;
  final DateTime Function() now;
  final WidgetBuilder recordEntryBuilder;

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

typedef _Outlook = ({String referenceMonth, List<_OutlookMonth> months});

class _OutlookMonth {
  const _OutlookMonth(this.calculation, this.stored);

  final HarvestForecast calculation;
  final Forecast? stored;

  String get periodMonth => calculation.periodMonth;
  bool get isManual => stored?.source == ForecastSource.manual;
  int? get effectiveSupplyG =>
      isManual ? stored!.predictedSupplyG : calculation.calculatedSupplyG;
}

class _StoredForecastLoadFailure implements Exception {
  const _StoredForecastLoadFailure();
}

class _ForecastScreenState extends State<ForecastScreen> {
  late Future<_Outlook> _outlook;
  late Future<AppUser?> _profile;
  bool _savingForecast = false;

  @override
  void initState() {
    super.initState();
    _outlook = _calculateOutlook();
    _profile = _readProfile();
  }

  @override
  void didUpdateWidget(ForecastScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loadHistory != oldWidget.loadHistory ||
        widget.loadStoredForecast != oldWidget.loadStoredForecast ||
        widget.now != oldWidget.now) {
      _outlook = _calculateOutlook();
    }
    if (widget.loadStaffProfile != oldWidget.loadStaffProfile) {
      _profile = _readProfile();
    }
  }

  Future<AppUser?> _readProfile() async {
    try {
      return await widget.loadStaffProfile();
    } catch (_) {
      // A missing or unavailable profile cannot expose admin controls.
      return null;
    }
  }

  Future<_Outlook> _calculateOutlook() async {
    final date = widget.now();
    final referenceMonth =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
    final records = await widget.loadHistory();
    final calculations = calculateHarvestForecast(
      history: records.map(
        (record) => (periodMonth: record.periodMonth, weightG: record.weightG),
      ),
      referenceMonth: referenceMonth,
    );
    try {
      final stored = await Future.wait([
        for (final month in calculations)
          widget.loadStoredForecast(month.periodMonth),
      ]);
      return (
        referenceMonth: referenceMonth,
        months: [
          for (final (index, month) in calculations.indexed)
            _OutlookMonth(month, stored[index]),
        ],
      );
    } catch (_) {
      throw const _StoredForecastLoadFailure();
    }
  }

  Future<bool> _saveMonth(String month, int grams) async {
    try {
      return switch (await widget.saveCalculated(month, grams)) {
        ForecastBaselineUpdate.created ||
        ForecastBaselineUpdate.updated ||
        ForecastBaselineUpdate.unchanged => true,
        ForecastBaselineUpdate.missingBaseline ||
        ForecastBaselineUpdate.missingDocument => false,
      };
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveOutlook(List<_OutlookMonth> months) async {
    if (_savingForecast) return;
    final eligible = [
      for (final month in months)
        if (month.calculation.calculatedSupplyG case final grams?)
          (period: month.periodMonth, grams: grams),
    ];
    if (eligible.isEmpty) return;
    setState(() => _savingForecast = true);
    final results = await Future.wait([
      for (final month in eligible) _saveMonth(month.period, month.grams),
    ]);
    if (!mounted) return;
    setState(() => _savingForecast = false);

    final failed = [
      for (final (index, month) in eligible.indexed)
        if (!results[index]) _monthLabel(context, month.period),
    ];
    final saved = eligible.length - failed.length;
    final message = failed.isEmpty
        ? 'Forecast saved for $saved ${saved == 1 ? 'month' : 'months'}.'
        : saved == 0
        ? 'Could not save forecast for ${failed.join(', ')}.'
        : 'Saved $saved of ${eligible.length} forecast months. Could not save: ${failed.join(', ')}.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    // The outlook continues to show the calculated values if every write failed.
    if (saved > 0) _refresh();
  }

  Future<void> _editPrediction(_OutlookMonth month) async {
    final stored = month.stored!;
    final saved = await showEditPredictionDialog(
      context,
      month: _monthLabel(context, month.periodMonth),
      initialWeight: _kilogramValue(
        month.effectiveSupplyG ?? stored.predictedSupplyG,
      ),
      initialNote: stored.adjustmentNote,
      save: (grams, note) => widget.saveManual(month.periodMonth, grams, note),
    );
    if (saved != true || !mounted) return;
    _refresh();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Manual prediction saved.')));
  }

  Future<void> _editPlanningDemand(_OutlookMonth month) async {
    final stored = month.stored!;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditPlanningDemandDialog(
        month: _monthLabel(context, month.periodMonth),
        initialWeight: stored.expectedDemandG == null
            ? ''
            : _kilogramValue(stored.expectedDemandG!),
        initialSeason:
            stored.seasonType ??
            switch (month.calculation.season) {
              HarvestSeason.lean => SeasonType.lean,
              HarvestSeason.peak => SeasonType.peak,
              _ => SeasonType.normal,
            },
        save: (grams, season) =>
            widget.savePlanningDemand(month.periodMonth, grams, season),
      ),
    );
    if (saved == true && mounted) _refresh();
  }

  void _refresh() {
    final nextOutlook = _calculateOutlook();
    setState(() {
      _outlook = nextOutlook;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Harvest Outlook')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton.icon(
              onPressed: () async {
                final saved = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: widget.recordEntryBuilder),
                );
                if (saved == true && context.mounted) {
                  _refresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Harvest record saved.')),
                  );
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Record harvest'),
            ),
            const SizedBox(height: 12),
            FutureBuilder<_Outlook>(
              future: _outlook,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading harvest history',
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        snapshot.error is _StoredForecastLoadFailure
                            ? 'Could not load saved forecasts from Firestore.'
                            : 'Could not load harvest history from Firestore.',
                      ),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  );
                }
                final outlook = snapshot.requireData;
                return FutureBuilder<AppUser?>(
                  future: _profile,
                  builder: (context, profile) => _OutlookPreview(
                    outlook: outlook,
                    saving: _savingForecast,
                    onSave: () => _saveOutlook(outlook.months),
                    onEdit:
                        profile.connectionState == ConnectionState.done &&
                            profile.data?.role == UserRole.admin
                        ? _editPrediction
                        : null,
                    onPlan:
                        profile.connectionState == ConnectionState.done &&
                            profile.data?.role == UserRole.admin
                        ? _editPlanningDemand
                        : null,
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _OutlookPreview extends StatelessWidget {
  const _OutlookPreview({
    required this.outlook,
    required this.saving,
    required this.onSave,
    this.onEdit,
    this.onPlan,
  });

  final _Outlook outlook;
  final bool saving;
  final VoidCallback onSave;
  final void Function(_OutlookMonth)? onEdit;
  final void Function(_OutlookMonth)? onPlan;

  @override
  Widget build(BuildContext context) {
    final months = outlook.months;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Next 3 months',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        Text(
          'As of ${_monthLabel(context, outlook.referenceMonth)}',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed:
              saving ||
                  months.every(
                    (month) => month.calculation.calculatedSupplyG == null,
                  )
              ? null
              : onSave,
          child: Text(saving ? 'Saving forecast…' : 'Save forecast'),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final minRowWidth = onEdit == null ? 300 : 410;
            Widget card(_OutlookMonth month) => _MonthCard(
              month: month,
              showEdit: onEdit != null && month.stored != null,
              onEdit: saving ? null : () => onEdit?.call(month),
              onPlan: onPlan != null && month.stored != null && !saving
                  ? () => onPlan!(month)
                  : null,
            );
            if (constraints.maxWidth < minRowWidth * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [for (final month in months) card(month)],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  for (final month in months) Expanded(child: card(month)),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        if (months.any((month) => month.effectiveSupplyG != null))
          _SupplyChart(outlook: months),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.showEdit,
    this.onEdit,
    this.onPlan,
  });

  final _OutlookMonth month;
  final bool showEdit;
  final VoidCallback? onEdit;
  final VoidCallback? onPlan;

  @override
  Widget build(BuildContext context) {
    final weightG = month.effectiveSupplyG;
    final baselineG = month.calculation.calculatedSupplyG;
    final seasonLabel = switch (month.calculation.season) {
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
          if (month.isManual) ...[
            const Text('Manual override', style: _detailStyle),
            Text(
              'Calculated baseline: ${baselineG == null ? 'Insufficient history' : _kilograms(baselineG)}',
              style: _detailStyle,
            ),
          ],
          if (seasonLabel != null) Text(seasonLabel, style: _detailStyle),
          if (month.stored?.expectedDemandG case final demand?)
            Text('Planned demand: ${_kilograms(demand)}', style: _detailStyle),
          if (month.stored?.seasonType case final season?)
            Text('Purchasing season: ${season.name}', style: _detailStyle),
          if (month.calculation.isLowConfidence)
            const Text('Low confidence', style: _detailStyle),
          if (showEdit)
            TextButton(onPressed: onEdit, child: const Text('Edit prediction')),
          if (onPlan != null)
            TextButton(
              onPressed: onPlan,
              child: const Text('Set purchasing demand'),
            ),
        ],
      ),
    );
  }
}

class _SupplyChart extends StatelessWidget {
  const _SupplyChart({required this.outlook});

  final List<_OutlookMonth> outlook;

  @override
  Widget build(BuildContext context) {
    final highestG = outlook.fold<int>(
      0,
      (highest, month) => math.max(highest, month.effectiveSupplyG ?? 0),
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
                          weightG: month.effectiveSupplyG,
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

String _kilograms(int grams) => '${_kilogramValue(grams)} kg';

String _kilogramValue(int grams) {
  final whole = grams ~/ 1000;
  final fraction = grams % 1000;
  if (fraction == 0) return '$whole';
  final decimals = fraction
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$decimals';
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
