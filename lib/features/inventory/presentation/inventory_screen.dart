import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

/// Manage Inventory Screen.
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manage Inventory'),
      ),
      body: const SizedBox.shrink(),
    );
  }
}
