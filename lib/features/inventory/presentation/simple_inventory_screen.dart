import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

/// SimpleInventoryItem models an inventory line item with name, quantity, and unit.
class SimpleInventoryItem {
  final String name;
  final double quantity;
  final String unit;
  final String section;

  const SimpleInventoryItem({
    required this.name,
    required this.quantity,
    required this.unit,
    this.section = '',
  });
}

/// SimpleInventoryScreen displays a clean inventory list for Tablea or Packaging.
///
/// Features:
/// - Grouping by section (e.g. Fermented vs. Dried for Tablea) or single list (Packaging)
/// - Sorting toggle by Name (A-Z) or Quantity (highest first)
/// - Lightweight, responsive cards showing item name, quantity, and unit.
class SimpleInventoryScreen extends StatefulWidget {
  final String title;
  final List<SimpleInventoryItem> items;
  final bool hasSections;

  const SimpleInventoryScreen({
    super.key,
    required this.title,
    required this.items,
    this.hasSections = false,
  });

  @override
  State<SimpleInventoryScreen> createState() => _SimpleInventoryScreenState();
}

class _SimpleInventoryScreenState extends State<SimpleInventoryScreen> {
  bool _sortByQuantity = false;

  @override
  Widget build(BuildContext context) {
    // Sort items copy based on user preference
    final sortedItems = List<SimpleInventoryItem>.from(widget.items);
    if (_sortByQuantity) {
      sortedItems.sort((a, b) => b.quantity.compareTo(a.quantity));
    } else {
      sortedItems.sort((a, b) => a.name.compareTo(b.name));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: Icon(
              _sortByQuantity ? Icons.sort_by_alpha_rounded : Icons.filter_list_rounded,
              color: AppColors.onAppBar,
            ),
            tooltip: _sortByQuantity ? 'Sort by Name' : 'Sort by Quantity',
            onPressed: () {
              setState(() => _sortByQuantity = !_sortByQuantity);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _sortByQuantity ? 'Sorted by quantity (highest first)' : 'Sorted by name (A-Z)',
                    style: const TextStyle(color: AppColors.onAppBar),
                  ),
                  duration: const Duration(seconds: 1),
                  backgroundColor: AppColors.primary,
                ),
              );
            },
          ),
        ],
      ),
      body: widget.hasSections
          ? _buildSectionedView(sortedItems)
          : _buildFlatList(sortedItems),
    );
  }

  /// Builds grouped sections (e.g. Fermented & Dried for Tablea)
  Widget _buildSectionedView(List<SimpleInventoryItem> items) {
    // Extract unique sections in original order
    final sections = items.map((e) => e.section).toSet().toList();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      itemCount: sections.length,
      itemBuilder: (context, sectionIndex) {
        final sectionName = sections[sectionIndex];
        final sectionItems = items.where((e) => e.section == sectionName).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8, top: 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: AppColors.buttonGold,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    sectionName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            ...sectionItems.map((item) => _buildItemCard(item)),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }

  /// Builds a single list (e.g. for Packaging)
  Widget _buildFlatList(List<SimpleInventoryItem> items) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _buildItemCard(items[index]);
      },
    );
  }

  Widget _buildItemCard(SimpleInventoryItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
          // Item avatar icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          // Item name
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          // Quantity & Unit badge (Flexible with FittedBox prevents narrow screen overflow)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${item.quantity.toInt()} ${item.unit}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
