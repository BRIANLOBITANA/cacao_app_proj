import 'package:material_ui/material_ui.dart';

class AppFormField extends StatelessWidget {
  const AppFormField({
    super.key,
    required this.label,
    required this.controller,
    this.requiredField = false,
    this.readOnly = false,
    this.keyboardType,
    this.validator,
    this.prefix,
    this.maxLines = 1,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final bool requiredField;
  final bool readOnly;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? prefix;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    readOnly: readOnly,
    keyboardType: keyboardType,
    maxLines: maxLines,
    validator: validator,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: requiredField ? '$label *' : label,
      prefixText: prefix,
    ),
  );
}
