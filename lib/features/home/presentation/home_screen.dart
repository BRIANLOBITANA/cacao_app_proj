import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cabinet_card.dart';
import '../../inventory/presentation/inventory_screen.dart';
import '../../monitoring/presentation/monitoring_screen.dart';
import '../../suppliers/presentation/suppliers_screen.dart';
import '../../forecast/presentation/forecast_screen.dart';

/// HomeScreen serves as the central hub for the cacao cooperative.
///
/// Flutter Concept - Scaffold & Grid Layout:
/// The Scaffold provides the visual structure (AppBar, Body, BottomNavigationBar).
/// We organize the dashboard cards into a 2x2 grid using a responsive LayoutBuilder
/// or GridView with explicit aspect ratios to avoid overflow across phone sizes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Section with Avatar, Greeting, and Notification Bell
              const _HomeHeaderSection(),

              const SizedBox(height: 18),

              // 2. Quick Status Banner (Cooperative announcement / highlight)
              const _HarvestSeasonBanner(),

              const SizedBox(height: 24),

              // 3. Section Title
              const Row(
                children: [
                  Icon(
                    Icons.dashboard_customize_outlined,
                    size: 18,
                    color: AppColors.accentDark,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Operations Cabinets',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 4. 2x2 Cabinet Drawer Grid
              _buildCabinetGrid(context),

              const SizedBox(height: 24),

              // 5. Quick Activity Summary Pill
              const _RecentActivityFooter(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedNavIndex,
        onTap: (index) {
          setState(() => _selectedNavIndex = index);
          if (index != 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  index == 1
                      ? 'Alerts: 3 batches pending review.'
                      : 'Profile: Maria Rodriguez (Cooperative Lead)',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('3'),
              backgroundColor: AppColors.warning,
              child: Icon(Icons.notifications_outlined),
            ),
            label: 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  /// Builds the 2x2 grid of cabinet drawers.
  /// Flutter Concept - GridView:
  /// Setting shrinkWrap: true and physics: NeverScrollableScrollPhysics allows the
  /// grid to smoothly integrate inside the parent SingleChildScrollView without scroll collision.
  Widget _buildCabinetGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Adjust childAspectRatio according to width for perfect card proportions
        final cardWidth = (constraints.maxWidth - 14) / 2;
        // Target card height around 190px for spacious drawer feel
        final childAspectRatio = cardWidth / 190;

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: childAspectRatio,
          children: [
            CabinetCard(
              icon: Icons.inventory_2_outlined,
              iconColor: AppColors.primary,
              title: 'Manage Inventory',
              description: 'Batches, stock in & out',
              stat: '128 kg in stock',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const InventoryScreen()),
                );
              },
            ),
            CabinetCard(
              icon: Icons.thermostat_outlined,
              iconColor: AppColors.warning,
              title: 'Monitor Cacao',
              description: 'Fermentation, drying',
              stat: '3 need attention',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MonitoringScreen()),
                );
              },
            ),
            CabinetCard(
              icon: Icons.verified_outlined,
              iconColor: AppColors.success,
              title: 'Supplier Quality',
              description: 'Farm ratings & grades',
              stat: '12 active suppliers',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SuppliersScreen()),
                );
              },
            ),
            CabinetCard(
              icon: Icons.trending_up_rounded,
              iconColor: AppColors.accentDark,
              title: 'Harvest Outlook',
              description: 'Yield & demand forecast',
              stat: 'Next mo: ~340 kg',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ForecastScreen()),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// Header with user profile initials avatar, greeting, cooperative name and notification bell
class _HomeHeaderSection extends StatelessWidget {
  const _HomeHeaderSection();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Avatar circle with initials "MR"
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.accent, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Text(
            'MR',
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),

        const SizedBox(width: 14),

        // Greeting and Cooperative Name
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning, Maria',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'San Pedro Cacao Growers Co-op',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Notification Bell Icon with unread dot
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            icon: const Badge(
              smallSize: 8,
              backgroundColor: AppColors.alert,
              child: Icon(
                Icons.notifications_outlined,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notifications: 3 batches need attention in drying zone B.'),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Informational banner showing current cooperative harvest season context
class _HarvestSeasonBanner extends StatelessWidget {
  const _HarvestSeasonBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.eco_rounded,
            color: AppColors.success,
            size: 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peak Main Crop Harvest • Week 14',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'Average bean fermentation score is 94/100.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small footer showing recent warehouse activity
class _RecentActivityFooter extends StatelessWidget {
  const _RecentActivityFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last Batch Received',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  'Batch #089 (Criollo) • 48 kg from Don Mateo',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            '2h ago',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
