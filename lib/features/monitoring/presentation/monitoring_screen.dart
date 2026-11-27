import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';

/// Monitor Cacao Screen.
///
/// Tracks fermentation boxes, drying solar beds, and bean moisture content.
///
/// Flutter Concept - LinearProgressIndicator & Custom UI:
/// LinearProgressIndicator visually represents a fraction between 0.0 and 1.0.
/// Combined with status badges, it provides cooperative managers an instant glance
/// at how close beans are to the optimal 7.0% storage moisture target.
class MonitoringScreen extends StatelessWidget {
  const MonitoringScreen({super.key});

  // Dummy batch monitoring data with stage, progress, and environmental telemetry
  final List<Map<String, dynamic>> _monitoringBatches = const [
    {
      'id': 'BATCH-2024-092',
      'variety': 'Trinitario Reserve',
      'stage': 'Sun Drying',
      'zone': 'Solar Bed 04',
      'statusLabel': 'Optimal Rate',
      'statusType': StatusType.optimal,
      'progress': 0.75, // 75% complete
      'daysElapsed': 5,
      'totalDays': 7,
      'moisture': '9.4%',
      'targetMoisture': '7.0%',
      'temp': '32°C',
      'note': 'Turned 3 times today. Uniform golden-brown surface color.',
    },
    {
      'id': 'BATCH-2024-095',
      'variety': 'Forastero Superior',
      'stage': 'Fermentation Box 2',
      'zone': 'Fermentation Bay A',
      'statusLabel': 'Needs Turning',
      'statusType': StatusType.attention,
      'progress': 0.40, // 40% complete
      'daysElapsed': 2,
      'totalDays': 5,
      'moisture': '38.5%',
      'targetMoisture': '45°C box temp',
      'temp': '48°C',
      'note': 'Temperature peaked. Aeration turn required within 3 hours.',
    },
    {
      'id': 'BATCH-2024-101',
      'variety': 'Trinitario Fine',
      'stage': 'Fermentation Box 1',
      'zone': 'Fermentation Bay B',
      'statusLabel': 'High Temp Alert',
      'statusType': StatusType.alert,
      'progress': 0.60,
      'daysElapsed': 3,
      'totalDays': 5,
      'moisture': '41.0%',
      'targetMoisture': '48°C max',
      'temp': '52°C',
      'note': 'Exceeding safe fermentation heat threshold. Shift banana leaf cover.',
    },
    {
      'id': 'BATCH-2024-087',
      'variety': 'Criollo Nacional',
      'stage': 'Final Conditioning',
      'zone': 'Solar Bed 01',
      'statusLabel': 'Ready for Storage',
      'statusType': StatusType.optimal,
      'progress': 0.95,
      'daysElapsed': 7,
      'totalDays': 7,
      'moisture': '7.1%',
      'targetMoisture': '7.0%',
      'temp': '28°C',
      'note': 'Cut-test confirms 92% well-fermented nibs. Ready to bag.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Monitor Cacao'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync sensors',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sensor telemetry synced successfully.')),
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
            // 1. Environmental Telemetry Summary Row
            const _TelemetrySummaryRow(),

            const SizedBox(height: 20),

            // 2. Section Header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Active Fermentation & Drying',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '3 Action Needed',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 3. Batch Monitoring Cards
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _monitoringBatches.length,
              separatorBuilder: (context, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final batch = _monitoringBatches[index];
                return _BatchMonitoringCard(batch: batch);
              },
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// 3-Card Summary Row displaying live sensor telemetry
class _TelemetrySummaryRow extends StatelessWidget {
  const _TelemetrySummaryRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _TelemetryCard(
            title: 'Ferment Temp',
            value: '48°C',
            subtitle: 'Target: 45-50°C',
            icon: Icons.thermostat_rounded,
            iconColor: AppColors.warning,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _TelemetryCard(
            title: 'Ambient Hum.',
            value: '72%',
            subtitle: 'Stable drying',
            icon: Icons.air_rounded,
            iconColor: AppColors.accentDark,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _TelemetryCard(
            title: 'Avg Moisture',
            value: '11.5%',
            subtitle: 'Target: < 7.5%',
            icon: Icons.water_drop_rounded,
            iconColor: AppColors.success,
          ),
        ),
      ],
    );
  }
}

/// Small metric card for the telemetry summary
class _TelemetryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;

  const _TelemetryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 18, color: iconColor),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Individual batch monitoring card with progress bar and status chip
class _BatchMonitoringCard extends StatelessWidget {
  final Map<String, dynamic> batch;

  const _BatchMonitoringCard({required this.batch});

  @override
  Widget build(BuildContext context) {
    final double progress = batch['progress'] as double;
    final int percent = (progress * 100).toInt();

    return Container(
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Batch ID & Green/Amber/Red Status Chip
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      batch['id'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    Text(
                      '${batch['variety']} • ${batch['zone']}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: batch['statusLabel'] as String,
                type: batch['statusType'] as StatusType,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Progress Bar Header (Stage & Day indicator)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${batch['stage']} (Day ${batch['daysElapsed']} of ${batch['totalDays']})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent% Complete',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Fake drying / fermentation progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getProgressColor(batch['statusType'] as StatusType),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Moisture & Sensor pill tags
          Row(
            children: [
              _SensorChip(
                icon: Icons.water_drop_outlined,
                label: 'Moisture: ${batch['moisture']}',
              ),
              const SizedBox(width: 8),
              _SensorChip(
                icon: Icons.thermostat_outlined,
                label: 'Temp: ${batch['temp']}',
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Sensory / action note
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    batch['note'] as String,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getProgressColor(StatusType type) {
    switch (type) {
      case StatusType.optimal:
        return AppColors.success;
      case StatusType.attention:
        return AppColors.warning;
      case StatusType.alert:
        return AppColors.alert;
      case StatusType.accent:
      case StatusType.neutral:
        return AppColors.accentDark;
    }
  }
}

class _SensorChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SensorChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
