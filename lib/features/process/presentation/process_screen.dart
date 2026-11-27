import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

/// Process Cacao Screen.
///
/// Flutter Concept - Form & Input Fields:
/// Forms in Flutter combine standard InputDecorations, DropdownButtons, and text fields
/// to provide a structured way for users to enter data. This is a prototype screen,
/// so tapping 'Save Batch' triggers immediate feedback via a SnackBar without backend storage.
class ProcessScreen extends StatefulWidget {
  const ProcessScreen({super.key});

  @override
  State<ProcessScreen> createState() => _ProcessScreenState();
}

class _ProcessScreenState extends State<ProcessScreen> {
  final TextEditingController _batchNumberController =
      TextEditingController(text: 'BATCH-2024-105');
  final TextEditingController _dateController =
      TextEditingController(text: 'Nov 28, 2026');
  final TextEditingController _weightController =
      TextEditingController(text: '50');

  String _selectedBeanType = 'Criollo';
  final List<String> _beanTypes = ['Criollo', 'Trinitario', 'Forastero'];

  String _selectedStage = 'Fresh Harvest';
  final List<String> _stages = [
    'Fresh Harvest',
    'Fermentation Box 1',
    'Sun Drying Bed',
    'Conditioning'
  ];

  @override
  void dispose() {
    _batchNumberController.dispose();
    _dateController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _saveBatch() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Batch ${_batchNumberController.text} ($_selectedBeanType, ${_weightController.text} kg) recorded!',
          style: const TextStyle(color: AppColors.onAppBar),
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Process Cacao'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card wrapping the form fields
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Intake & Batch Setup',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Register incoming cacao pods or wet beans into the processing pipeline.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 28),

                  // 1. Batch Number Field
                  const Text(
                    'Batch Number',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _batchNumberController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.qr_code_2_rounded, size: 20),
                      hintText: 'e.g. BATCH-2024-001',
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Date Field
                  const Text(
                    'Date Received',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _dateController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                      hintText: 'Select intake date',
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. Bean Type Dropdown
                  const Text(
                    'Bean Variety',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBeanType,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.eco_outlined, size: 20),
                    ),
                    items: _beanTypes.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedBeanType = val);
                    },
                  ),

                  const SizedBox(height: 16),

                  // 4. Weight Field
                  const Text(
                    'Weight (kg)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.scale_outlined, size: 20),
                      suffixText: 'kg',
                      hintText: 'Weight in kilograms',
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 5. Starting Stage Dropdown
                  const Text(
                    'Starting Stage',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedStage,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.timelapse_rounded, size: 20),
                    ),
                    items: _stages.map((stage) {
                      return DropdownMenuItem(
                        value: stage,
                        child: Text(stage),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStage = val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Save Batch Button
            ElevatedButton(
              onPressed: _saveBatch,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 20),
                  SizedBox(width: 8),
                  Text('Save Batch'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
