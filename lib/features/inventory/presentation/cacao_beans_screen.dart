import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';

/// Cacao Beans Inventory Screen.
///
/// Flutter Concept - TabBar & TabBarView:
/// DefaultTabController coordinates tab selection with the TabBar and TabBarView
/// without needing a manual TabController state. Each tab displays a clean list
/// showing ONLY: Batch Number, Date, and Status badge.
class CacaoBeansScreen extends StatelessWidget {
  const CacaoBeansScreen({super.key});

  final List<Map<String, dynamic>> _fermentedBatches = const [
    {
      'id': 'BATCH-2024-095',
      'date': 'May 18, 2024',
      'status': 'Fermenting',
      'statusType': StatusType.attention,
    },
    {
      'id': 'BATCH-2024-101',
      'date': 'May 15, 2024',
      'status': 'Aerated',
      'statusType': StatusType.optimal,
    },
    {
      'id': 'BATCH-2024-104',
      'date': 'May 12, 2024',
      'status': 'Checking Heat',
      'statusType': StatusType.attention,
    },
    {
      'id': 'BATCH-2024-108',
      'date': 'May 10, 2024',
      'status': 'Fermented Complete',
      'statusType': StatusType.optimal,
    },
  ];

  final List<Map<String, dynamic>> _driedBatches = const [
    {
      'id': 'BATCH-2024-089',
      'date': 'May 22, 2024',
      'status': 'Stored',
      'statusType': StatusType.optimal,
    },
    {
      'id': 'BATCH-2024-092',
      'date': 'May 20, 2024',
      'status': 'Drying 75%',
      'statusType': StatusType.attention,
    },
    {
      'id': 'BATCH-2024-098',
      'date': 'May 16, 2024',
      'status': 'Stored',
      'statusType': StatusType.optimal,
    },
    {
      'id': 'BATCH-2024-106',
      'date': 'May 08, 2024',
      'status': 'Conditioned',
      'statusType': StatusType.optimal,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Cacao Beans'),
          bottom: const TabBar(
            indicatorColor: AppColors.buttonGold,
            indicatorWeight: 3,
            labelColor: AppColors.onAppBar,
            unselectedLabelColor: Color(0xFFB8A99A),
            labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            tabs: [
              Tab(text: 'Fermented Beans'),
              Tab(text: 'Dried Beans'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildBatchList(_fermentedBatches),
            _buildBatchList(_driedBatches),
          ],
        ),
      ),
    );
  }

  Widget _buildBatchList(List<Map<String, dynamic>> batches) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      itemCount: batches.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final batch = batches[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Batch QR icon badge
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              // Batch ID & Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      batch['id'] as String,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          batch['date'] as String,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Status Badge ONLY (Flexible prevents overflow on narrow screens)
              Flexible(
                child: StatusBadge(
                  label: batch['status'] as String,
                  type: batch['statusType'] as StatusType,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
