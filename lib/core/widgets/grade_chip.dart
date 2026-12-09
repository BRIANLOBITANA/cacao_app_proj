import 'package:material_ui/material_ui.dart';

import '../../models/firestore_enums.dart';
import 'status_badge.dart';

/// Chip for a supplier or delivery grade (A to D), or "Ungraded" when [grade]
/// is null. Built on [StatusBadge] so it matches the other status chips.
class GradeChip extends StatelessWidget {
  const GradeChip({super.key, required this.grade});

  final SupplierGrade? grade;

  @override
  Widget build(BuildContext context) {
    final grade = this.grade;
    return StatusBadge(
      label: grade == null ? 'Ungraded' : 'Grade ${grade.wireValue}',
      type: switch (grade) {
        SupplierGrade.a => StatusType.optimal,
        SupplierGrade.b => StatusType.accent,
        SupplierGrade.c => StatusType.attention,
        SupplierGrade.d => StatusType.alert,
        null => StatusType.neutral,
      },
    );
  }
}
