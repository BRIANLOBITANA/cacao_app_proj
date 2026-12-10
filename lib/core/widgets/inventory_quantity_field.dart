import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class InventoryQuantityField extends StatelessWidget {
  const InventoryQuantityField({
    super.key,
    required this.controller,
    required this.label,
    required this.unit,
    this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final String unit;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: TextInputType.numberWithOptions(decimal: unit == 'kg'),
    inputFormatters: [
      FilteringTextInputFormatter.allow(
        unit == 'kg' ? RegExp(r'^\d*(?:[.]\d?)?$') : RegExp(r'^\d*$'),
      ),
    ],
    decoration: InputDecoration(labelText: label, suffixText: unit),
  );
}
