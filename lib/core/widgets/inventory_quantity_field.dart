import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class InventoryQuantityField extends StatelessWidget {
  const InventoryQuantityField({
    super.key,
    required this.controller,
    required this.label,
    required this.unit,
    this.onChanged,
    this.decimalPlaces = 1,
  });
  final TextEditingController controller;
  final String label;
  final String unit;
  final ValueChanged<String>? onChanged;
  final int decimalPlaces;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: TextInputType.numberWithOptions(decimal: unit == 'kg'),
    inputFormatters: [
      FilteringTextInputFormatter.allow(
        unit == 'kg'
            ? RegExp('^\\d*(?:[.]\\d{0,$decimalPlaces})?\$')
            : RegExp(r'^\d*$'),
      ),
    ],
    decoration: InputDecoration(
      labelText: label,
      suffixText: label.endsWith('(kg)') ? null : unit,
    ),
  );
}
