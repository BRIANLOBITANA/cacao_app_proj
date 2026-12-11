import 'package:material_ui/material_ui.dart';

import 'theme/app_colors.dart';

({IconData icon, Color color, String categoryLabel}) activityStyle(
  String action,
  String entityType,
) {
  final normalizedEntity = entityType.toLowerCase();
  final normalizedAction = action.toLowerCase();

  if (normalizedEntity == 'requisition' ||
      normalizedEntity == 'requisitionassignment') {
    return switch (normalizedAction) {
      'approve' => (
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.success,
        categoryLabel: 'Requisition',
      ),
      'deny' || 'cancel' => (
        icon: Icons.cancel_outlined,
        color: AppColors.alert,
        categoryLabel: 'Requisition',
      ),
      'submit' => (
        icon: Icons.send_outlined,
        color: AppColors.warning,
        categoryLabel: 'Requisition',
      ),
      'reconcile' || 'purchase' || 'issue_cash' || 'record_receipts' => (
        icon: Icons.receipt_long_outlined,
        color: AppColors.accentDark,
        categoryLabel: 'Requisition',
      ),
      _ => (
        icon: Icons.description_outlined,
        color: AppColors.primary,
        categoryLabel: 'Requisition',
      ),
    };
  }

  if (normalizedEntity == 'inventoryitem' || normalizedEntity == 'inventory') {
    return switch (normalizedAction) {
      'stock_in' => (
        icon: Icons.south_rounded,
        color: AppColors.success,
        categoryLabel: 'Inventory',
      ),
      'stock_out' => (
        icon: Icons.north_rounded,
        color: AppColors.warning,
        categoryLabel: 'Inventory',
      ),
      'reconcile' => (
        icon: Icons.fact_check_outlined,
        color: AppColors.accentDark,
        categoryLabel: 'Inventory',
      ),
      _ => (
        icon: Icons.inventory_2_outlined,
        color: AppColors.primary,
        categoryLabel: 'Inventory',
      ),
    };
  }

  if (normalizedEntity == 'fermentationbatch' || normalizedEntity == 'batch') {
    return (
      icon: normalizedAction == 'complete'
          ? Icons.task_alt_rounded
          : Icons.science_outlined,
      color: normalizedAction == 'complete'
          ? AppColors.success
          : AppColors.accentDark,
      categoryLabel: 'Fermentation',
    );
  }

  if (normalizedEntity == 'inspection') {
    return (
      icon: Icons.verified_outlined,
      color: AppColors.success,
      categoryLabel: 'Inspection',
    );
  }

  if (normalizedEntity == 'harvestrecord') {
    return (
      icon: Icons.agriculture_outlined,
      color: AppColors.forecastPositive,
      categoryLabel: 'Harvest',
    );
  }

  if (normalizedEntity == 'user') {
    return (
      icon: Icons.person_outline_rounded,
      color: AppColors.primaryLight,
      categoryLabel: 'Profile',
    );
  }

  return (
    icon: Icons.history_rounded,
    color: AppColors.textSecondary,
    categoryLabel: entityType,
  );
}
