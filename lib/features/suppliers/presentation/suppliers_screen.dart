import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';

/// Supplier Quality Screen.
///
/// Displays cooperative farm quality audits, performance ratings, and defect rates.
///
/// Flutter Concept - Custom Card Layouts:
/// Combining Row, Column, and flexible Expanded widgets allows creating informative
/// multi-metric cards that adapt seamlessly across narrow and wide screens.
class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  final List<Map<String, dynamic>> _suppliers = const [
    {
      'name': 'Don Mateo Rivera',
      'farm': 'Finca El Sol',
      'location': 'Alta Verapaz, Sector 4',
      'rating': 4.9,
      'grade': 'Grade A+',
      'gradeType': StatusType.optimal,
      'defects': '0.8% defect rate',
      'defectCount': 'Very Low',
      'batchesCount': 28,
      'description': 'Reliable supplier of well-fermented Criollo beans, consistently delivers on schedule.',
      'initials': 'MR',
    },
    {
      'name': 'Elena Ramos',
      'farm': 'Parcela Las Brisas',
      'location': 'Cobán Highlands',
      'rating': 4.8,
      'grade': 'Grade A',
      'gradeType': StatusType.optimal,
      'defects': '1.2% defect rate',
      'defectCount': 'Low',
      'batchesCount': 22,
      'description': 'High-elevation shade-grown cacao with excellent bean uniformity and low moisture.',
      'initials': 'ER',
    },
    {
      'name': 'Finca Santa Rosa',
      'farm': 'Cooperativa Agrícola',
      'location': 'Rio Dulce Valley',
      'rating': 4.6,
      'grade': 'Grade A',
      'gradeType': StatusType.optimal,
      'defects': '1.9% defect rate',
      'defectCount': 'Low',
      'batchesCount': 35,
      'description': 'Top producer of aromatic Trinitario lots with consistent post-harvest protocol adherence.',
      'initials': 'SR',
    },
    {
      'name': 'Carlos Mendez',
      'farm': 'Rancho Flor de Cacao',
      'location': 'San Pedro Valley',
      'rating': 4.2,
      'grade': 'Grade B+',
      'gradeType': StatusType.attention,
      'defects': '3.4% defect rate',
      'defectCount': 'Moderate',
      'batchesCount': 14,
      'description': 'Steady harvest volumes; currently transitioning farm practices to reduce slaty beans.',
      'initials': 'CM',
    },
    {
      'name': 'Sociedad Bosque Verde',
      'farm': 'Agroforestería Comunitaria',
      'location': 'Sierra de las Minas',
      'rating': 4.9,
      'grade': 'Grade A+',
      'gradeType': StatusType.optimal,
      'defects': '0.5% defect rate',
      'defectCount': 'Minimal',
      'batchesCount': 19,
      'description': 'Award-winning agroforestry collective delivering hand-sorted, export-grade micro-lots.',
      'initials': 'BV',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Supplier Quality'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort suppliers',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sorted by highest quality rating.')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Section Header (starts right under the app bar)
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Active Member Farms (12)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Average Grade: A',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 2. Supplier Cards List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _suppliers.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final supplier = _suppliers[index];
                return _SupplierCard(supplier: supplier);
              },
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Individual supplier quality card
class _SupplierCard extends StatelessWidget {
  final Map<String, dynamic> supplier;

  const _SupplierCard({required this.supplier});

  @override
  Widget build(BuildContext context) {
    final double rating = supplier['rating'] as double;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.8),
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
          // Top Row: Avatar Initials, Name, Grade Badge
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  supplier['initials'] as String,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier['name'] as String,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${supplier['farm']} • ${supplier['location']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: supplier['grade'] as String,
                type: supplier['gradeType'] as StatusType,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Rating & Defects Stat Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Star Rating
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.accent,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${supplier['batchesCount']} batches)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),

                // Defect Percentage
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      supplier['defects'] as String,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Supplier description (max 2 lines with ellipsis)
          Text(
            supplier['description'] as String,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
