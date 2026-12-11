import 'package:material_ui/material_ui.dart';

import '../../../core/weights.dart';
import '../../../models/firestore_enums.dart';

class EditPlanningDemandDialog extends StatefulWidget {
  const EditPlanningDemandDialog({
    super.key,
    required this.month,
    required this.initialWeight,
    required this.initialSeason,
    required this.save,
  });

  final String month;
  final String initialWeight;
  final SeasonType initialSeason;
  final Future<void> Function(int grams, SeasonType season) save;

  @override
  State<EditPlanningDemandDialog> createState() =>
      _EditPlanningDemandDialogState();
}

class _EditPlanningDemandDialogState extends State<EditPlanningDemandDialog> {
  final _form = GlobalKey<FormState>();
  late final _weight = TextEditingController(text: widget.initialWeight);
  late SeasonType _season = widget.initialSeason;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.save(parseKgToGrams(_weight.text)!, _season);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text('Purchasing demand for ${widget.month}'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            TextFormField(
              controller: _weight,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Expected demand (kg)',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => (parseKgToGrams(value) ?? 0) <= 0
                  ? 'Enter a positive weight to three decimal places.'
                  : null,
            ),
            DropdownButtonFormField<SeasonType>(
              initialValue: _season,
              decoration: const InputDecoration(labelText: 'Purchasing season'),
              items: [
                for (final season in SeasonType.values)
                  DropdownMenuItem(value: season, child: Text(season.name)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _season = value!),
            ),
            if (_failed)
              const Text('Could not save purchasing demand. Try again.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving demand…' : 'Save demand'),
        ),
      ],
    ),
  );
}
