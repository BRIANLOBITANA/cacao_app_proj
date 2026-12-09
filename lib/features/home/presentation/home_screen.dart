import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cabinet_card.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/staff_session.dart';
import '../../../models/firestore_enums.dart';
import '../../requisitions/presentation/requisition_list_screen.dart';
import '../../requisitions/requisition_providers.dart';
import '../../inventory/presentation/inventory_screen.dart';
import '../../suppliers/presentation/suppliers_screen.dart';
import '../../forecast/presentation/forecast_screen.dart';

/// HomeScreen serves as the central hub for the cacao cooperative.
///
/// Flutter Concept - Scaffold with Profile in AppBar & Single Column Layout:
/// - AppBar incorporates the user avatar and greeting alongside the notification bell.
/// - Forecast alert card includes dynamic color coding for positive/negative states.
/// - Single-column cabinet cards for straightforward mobile navigation.
/// - Recent Activities container styled cleanly with cabinet card aesthetics.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedNavIndex = 0;

  // Toggle variable: true = positive growth (+9.7%), false = decline/warning (-4.2%)
  // Can be easily flipped to preview both states.
  final bool _isForecastPositive = true;

  @override
  Widget build(BuildContext context) {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final staff = android ? ref.watch(staffProvider).value : null;
    if (staff?.role == UserRole.procurementOfficer) ref.watch(deviceReadyProvider);
    final name = staff?.name ?? 'Maria';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            // Staff avatar
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.buttonGold, width: 1.8),
              ),
              alignment: Alignment.center,
              child: Text(
                name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.onAppBar,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // User greeting and cooperative name
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Welcome, $name',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onAppBar,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'San Pedro Cacao Co-op',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFD7CCC8),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Badge(
              smallSize: 8,
              backgroundColor: AppColors.buttonGold,
              child: Icon(Icons.notifications_outlined),
            ),
            tooltip: 'Notifications',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notifications: 3 batches need attention in drying zone B.'),
                ),
              );
            },
          ),
          if (staff != null) IconButton(icon: const Icon(Icons.logout), tooltip: 'Sign out',
              onPressed: () => ref.read(authProvider).signOut()),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Color-coded Forecast Alert Card
              _ForecastAlertCard(
                isPositive: _isForecastPositive,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ForecastScreen()),
                  );
                },
              ),

              const SizedBox(height: 20),

              // 2. Section Title: Operations Cabinets
              const Row(
                children: [
                  Icon(
                    Icons.dashboard_customize_outlined,
                    size: 18,
                    color: AppColors.primary,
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

              const SizedBox(height: 12),

              // 3. Single Column Cabinets (Order: Inventory, Supplier, Forecast)
              CabinetCard(
                icon: Icons.inventory_2_outlined,
                iconColor: AppColors.primary,
                title: 'Manage Inventory',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const InventoryScreen()),
                  );
                },
              ),
              if (staff != null) CabinetCard(
                icon: Icons.receipt_long_outlined,
                title: 'Requisitions',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RequisitionListScreen())),
              ),
              CabinetCard(
                icon: Icons.verified_outlined,
                iconColor: AppColors.success,
                title: 'Supplier Quality',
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
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ForecastScreen()),
                  );
                },
              ),

              const SizedBox(height: 20),

              // 4. Section Title: Recent Activities (placed OUTSIDE the container)
              const Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Recent Activities',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // 5. Recent Activities Container (styled matching cabinet cards)
              const _RecentActivitiesCard(),

              const SizedBox(height: 16),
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
                      : 'Profile: $name',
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
}

/// Compact color-coded forecast alert card
class _ForecastAlertCard extends StatelessWidget {
  final bool isPositive;
  final VoidCallback onTap;

  const _ForecastAlertCard({
    required this.isPositive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isPositive ? AppColors.forecastPositive : AppColors.forecastNegative;
    final tintBg = isPositive ? AppColors.forecastPositiveLight : AppColors.forecastNegativeLight;
    final iconColor = isPositive ? AppColors.forecastPositive : AppColors.forecastNegative;
    final icon = isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded;
    final message = isPositive
        ? 'Forecast: ~340 kg of cacao beans expected next month (+9.7%)'
        : 'Forecast: ~280 kg expected next month (-4.2% decline alert)';

    return Container(
      decoration: BoxDecoration(
        color: tintBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.8),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: iconColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Recent Activities container styled identically to cabinet cards
class _RecentActivitiesCard extends StatelessWidget {
  const _RecentActivitiesCard();

  final List<Map<String, dynamic>> _activities = const [
    {
      'icon': Icons.wb_sunny_outlined,
      'color': AppColors.warning,
      'text': 'Batch 014 moved to drying bed 02',
      'time': '15m ago',
    },
    {
      'icon': Icons.inventory_2_outlined,
      'color': AppColors.primary,
      'text': 'Batch 011 bagged & stored (48 kg Criollo)',
      'time': '1h ago',
    },
    {
      'icon': Icons.rotate_right_rounded,
      'color': AppColors.accentDark,
      'text': 'Fermentation Box 2 aerated and turned',
      'time': '3h ago',
    },
    {
      'icon': Icons.verified_outlined,
      'color': AppColors.success,
      'text': 'Quality grade A awarded to Don Mateo lot',
      'time': '5h ago',
    },
    {
      'icon': Icons.local_shipping_outlined,
      'color': AppColors.buttonGold,
      'text': 'Tablea shipment dispatched (150 packs)',
      'time': '1d ago',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: List.generate(_activities.length, (index) {
          final activity = _activities[index];
          final isLast = index == _activities.length - 1;

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    activity['icon'] as IconData,
                    size: 16,
                    color: activity['color'] as Color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    activity['text'] as String,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  activity['time'] as String,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
