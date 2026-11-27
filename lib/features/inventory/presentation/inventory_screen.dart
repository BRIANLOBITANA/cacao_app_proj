import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import 'cacao_beans_screen.dart';
import 'simple_inventory_screen.dart';

/// Manage Inventory Hub Screen.
///
/// Flutter Concept - Hub Navigation:
/// Presents 3 simple choice cards:
/// 1. Cacao Beans -> Tabbed screen (Fermented Beans / Dried Beans)
/// 2. Tablea -> Sectioned inventory (Fermented / Dried) with sorting
/// 3. Packaging -> Simple inventory with sorting
class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  // Tablea dummy dataset (has Fermented and Dried sections)
  static const List<SimpleInventoryItem> _tableaItems = [
    SimpleInventoryItem(
      name: 'Pure Dark Tablea (Rolls)',
      quantity: 140,
      unit: 'packs',
      section: 'Fermented Tablea',
    ),
    SimpleInventoryItem(
      name: 'Unsweetened Tablea Discs (250g)',
      quantity: 85,
      unit: 'tins',
      section: 'Fermented Tablea',
    ),
    SimpleInventoryItem(
      name: 'Traditional Roasted Discs (500g)',
      quantity: 60,
      unit: 'pouches',
      section: 'Dried Tablea',
    ),
    SimpleInventoryItem(
      name: 'Cooperative Blend Tablea (1kg)',
      quantity: 32,
      unit: 'boxes',
      section: 'Dried Tablea',
    ),
  ];

  // Packaging dummy dataset
  static const List<SimpleInventoryItem> _packagingItems = [
    SimpleInventoryItem(name: 'Jute Sacks (60kg)', quantity: 350, unit: 'pcs'),
    SimpleInventoryItem(name: 'GrainPro Moisture Liners', quantity: 280, unit: 'pcs'),
    SimpleInventoryItem(name: 'Kraft Tablea Pouches (250g)', quantity: 1200, unit: 'pcs'),
    SimpleInventoryItem(name: 'Tin Canisters (500g)', quantity: 450, unit: 'pcs'),
    SimpleInventoryItem(name: 'Branded Sealing Stickers', quantity: 3000, unit: 'pcs'),
    SimpleInventoryItem(name: 'Cardboard Master Cartons', quantity: 180, unit: 'pcs'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manage Inventory'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inventory Categories',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select a stock category to view active lots and storage units.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),

            // Choice 1: Cacao Beans
            _InventoryChoiceCard(
              icon: Icons.eco_rounded,
              title: 'Cacao Beans',
              subtitle: 'Fermented & dried bean batches',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CacaoBeansScreen()),
                );
              },
            ),

            const SizedBox(height: 14),

            // Choice 2: Tablea
            _InventoryChoiceCard(
              icon: Icons.cookie_outlined,
              title: 'Tablea',
              subtitle: 'Fermented & dried processed tablea stock',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SimpleInventoryScreen(
                      title: 'Tablea Inventory',
                      items: _tableaItems,
                      hasSections: true,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 14),

            // Choice 3: Packaging
            _InventoryChoiceCard(
              icon: Icons.inventory_2_outlined,
              title: 'Packaging',
              subtitle: 'Sacks, liners, pouches, & cartons',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SimpleInventoryScreen(
                      title: 'Packaging Stock',
                      items: _packagingItems,
                      hasSections: false,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A choice card for the Inventory Hub
class _InventoryChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _InventoryChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            child: Row(
              children: [
                // Category icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: 26,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                // Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppColors.textMuted.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
