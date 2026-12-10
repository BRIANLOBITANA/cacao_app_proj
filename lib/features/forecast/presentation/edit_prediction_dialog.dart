import 'package:material_ui/material_ui.dart';

Future<bool?> showEditPredictionDialog(
  BuildContext context, {
  required String month,
  required String initialWeight,
  required String? initialNote,
  required Future<void> Function(int grams, String? note) save,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _EditPredictionDialog(
    month: month,
    initialWeight: initialWeight,
    initialNote: initialNote,
    save: save,
  ),
);

class _EditPredictionDialog extends StatefulWidget {
  const _EditPredictionDialog({
    required this.month,
    required this.initialWeight,
    required this.initialNote,
    required this.save,
  });

  final String month;
  final String initialWeight;
  final String? initialNote;
  final Future<void> Function(int grams, String? note) save;

  @override
  State<_EditPredictionDialog> createState() => _EditPredictionDialogState();
}

class _EditPredictionDialogState extends State<_EditPredictionDialog> {
  final _form = GlobalKey<FormState>();
  late final _weight = TextEditingController(text: widget.initialWeight);
  late final _note = TextEditingController(text: widget.initialNote);
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _weight.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final grams = _gramsFromKg(_weight.text)!;
    final note = _note.text.trim();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.save(grams, note.isEmpty ? null : note);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text('Edit prediction for ${widget.month}'),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            TextFormField(
              enabled: !_saving,
              controller: _weight,
              decoration: const InputDecoration(labelText: 'Prediction (kg)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) => _gramsFromKg(value ?? '') == null
                  ? 'Enter 0 or more kg, using up to 3 decimal places.'
                  : null,
            ),
            TextFormField(
              enabled: !_saving,
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Adjustment note (optional)',
              ),
              validator: (value) => (value?.trim().length ?? 0) > 250
                  ? 'Use at most 250 characters.'
                  : null,
            ),
            if (_failed)
              Text(
                'Could not save the manual prediction. Check your connection and access, then try again.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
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
          child: Text(_saving ? 'Saving prediction…' : 'Save prediction'),
        ),
      ],
    ),
  );
}

final _kgFormat = RegExp(r'^(?:[0-9]+(?:\.[0-9]{1,3})?|\.[0-9]{1,3})$');

int? _gramsFromKg(String input) {
  final kg = input.trim();
  if (!_kgFormat.hasMatch(kg)) return null;
  final parts = kg.split('.');
  final fraction = parts.length == 2 ? parts.last.padRight(3, '0') : '000';
  return int.tryParse('${parts.first}$fraction', radix: 10);
}
