import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';

/// Supplier Quality Screen.
///
/// Displays cooperative farm quality audits, certification tiers, and defect ratings.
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
      'certifications': 'Organic • Fair Trade',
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
      'certifications': 'Rainforest Alliance',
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
      'certifications': 'Fair Trade',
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
      'certifications': 'In Transition',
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
      'certifications': 'Bird Friendly • Organic',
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Cooperative Quality Benchmark Overview Card
            const _QualityOverviewCard(),

            const SizedBox(height: 18),

            // 2. Section Header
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

            // 3. Supplier Cards List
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

/// Header card showing aggregate cooperative quality metrics
class _QualityOverviewCard extends StatelessWidget {
  const _QualityOverviewCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cooperative Quality Standard',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'ISO / Fine Flavor',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '98.2% Export-Grade Acceptance',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.surface,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'All suppliers meet the maximum 3% mold/slaty bean tolerance threshold.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.surfaceVariant.withValues(alpha: 0.8),
            ),
          ),
        ],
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
          // Top Row: Avatar Initials, Name, Grade Badge
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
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

          const SizedBox(height: 8),

          // Certification badges footer
          Row(
            children: [
              const Icon(
                Icons.verified_outlined,
                size: 13,
                color: AppColors.accentDark,
              ),
              const SizedBox(width: 4),
              Text(
                'Certifications: ${supplier['certifications']}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
