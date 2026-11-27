import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

/// Harvest Outlook Screen.
///
/// Flutter Concept - CustomPaint for Visual Charts:
/// Rather than introducing heavy external dependencies, Flutter's CustomPainter lets us
/// draw custom line charts, curved gradients, and axis labels directly with high performance.
class ForecastScreen extends StatefulWidget {
  const ForecastScreen({super.key});

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  String _selectedPeriod = 'Next Month';
  final List<String> _periods = [
    'Last 3M',
    'This Month',
    'Next Month',
    '6 Months',
    'Full Year',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Harvest Outlook'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Export report',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Harvest report summary exported to PDF.')),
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
            // 1. Month Selector Chips Row
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _periods.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final period = _periods[index];
                  final isSelected = _selectedPeriod == period;

                  return ChoiceChip(
                    label: Text(period),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPeriod = period);
                      }
                    },
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.surface : AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // 2. Three Metric Stat Cards Row (Forecast, Last Month, Change %)
            const _ForecastStatCardsRow(),

            const SizedBox(height: 20),

            // 3. Harvest Yield Trend Line Chart (drawn with CustomPaint)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Chart Header & Legend
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yield & Demand Trajectory',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Kilograms harvested vs projected intake',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.auto_graph_rounded, size: 14, color: AppColors.accentDark),
                            SizedBox(width: 4),
                            Text(
                              'AI Forecast',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Custom-painted line chart canvas
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _HarvestLineChartPainter(),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Chart Legend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLegendItem(AppColors.primary, 'Historical Yield'),
                      const SizedBox(width: 18),
                      _buildLegendItem(AppColors.accent, 'Projected Intake (Dashed)'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 4. Variety Projections & Recommendations
            const _VarietyProjectionSection(),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Three Stat Cards: Forecast, Last Month, Change %
class _ForecastStatCardsRow extends StatelessWidget {
  const _ForecastStatCardsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _StatCard(
            label: 'Forecast',
            value: '~340 kg',
            sublabel: 'Est. next month',
            accentColor: AppColors.accentDark,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Last month',
            value: '310 kg',
            sublabel: 'Delivered',
            accentColor: AppColors.primary,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Change %',
            value: '+9.7%',
            sublabel: 'MoM Growth',
            accentColor: AppColors.success,
            isPositive: true,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;
  final Color accentColor;
  final bool isPositive;

  const _StatCard({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.accentColor,
    this.isPositive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (isPositive)
                const Icon(
                  Icons.arrow_upward_rounded,
                  size: 14,
                  color: AppColors.success,
                ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// CustomPainter that renders a smooth Bézier line chart for harvest outlook
class _HarvestLineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Margins for axes
    const leftMargin = 32.0;
    const bottomMargin = 24.0;
    const topMargin = 12.0;
    const rightMargin = 12.0;

    final chartWidth = w - leftMargin - rightMargin;
    final chartHeight = h - bottomMargin - topMargin;

    // 1. Draw horizontal grid lines and Y-axis labels
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.6)
      ..strokeWidth = 1.0;

    const yValues = [100, 200, 300, 400];
    const textStyle = TextStyle(
      color: AppColors.textMuted,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );

    for (int i = 0; i < yValues.length; i++) {
      final yPos = topMargin + chartHeight - (i * (chartHeight / (yValues.length - 1)));
      canvas.drawLine(
        Offset(leftMargin, yPos),
        Offset(w - rightMargin, yPos),
        gridPaint,
      );

      // Label text
      final textSpan = TextSpan(text: '${yValues[i]}', style: textStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(0, yPos - 6));
    }

    // Normalized data points for months [Jan, Feb, Mar, Apr, May, Jun(proj), Jul(proj)]
    // values in kg: [180, 220, 260, 290, 310, 340, 365]
    final dataPoints = [180.0, 220.0, 260.0, 290.0, 310.0, 340.0, 365.0];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun*', 'Jul*'];
    final dxStep = chartWidth / (dataPoints.length - 1);

    // Compute canvas offsets for each data point
    final List<Offset> points = [];
    for (int i = 0; i < dataPoints.length; i++) {
      final x = leftMargin + (i * dxStep);
      // Map 100..400 to chartHeight..0
      final normalizedY = (dataPoints[i] - 100) / 300;
      final y = topMargin + chartHeight - (normalizedY * chartHeight);
      points.add(Offset(x, y));

      // Draw X-axis month label
      final monthSpan = TextSpan(
        text: months[i],
        style: TextStyle(
          color: i >= 5 ? AppColors.accentDark : AppColors.textSecondary,
          fontSize: 11,
          fontWeight: i >= 5 ? FontWeight.w700 : FontWeight.w500,
        ),
      );
      final monthPainter = TextPainter(
        text: monthSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      monthPainter.paint(canvas, Offset(x - (monthPainter.width / 2), h - bottomMargin + 6));
    }

    // 2. Draw smooth cubic Bézier curve connecting points
    final linePath = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final controlX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    // 3. Draw gradient fill below the curve
    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, topMargin + chartHeight)
      ..lineTo(points.first.dx, topMargin + chartHeight)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accentLight.withValues(alpha: 0.4),
          AppColors.background.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(fillPath, fillPaint);

    // 4. Draw main line stroke
    final strokePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // 5. Draw data point circles and highlight the current forecast month (Jun*)
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isForecast = i >= 5;

      // Outer ring
      canvas.drawCircle(
        p,
        isForecast ? 5.5 : 4.0,
        Paint()
          ..color = isForecast ? AppColors.accent : AppColors.primary
          ..style = PaintingStyle.fill,
      );
      // Inner dot
      canvas.drawCircle(
        p,
        isForecast ? 2.5 : 2.0,
        Paint()
          ..color = AppColors.surface
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Variety demand projections breakdown section
class _VarietyProjectionSection extends StatelessWidget {
  const _VarietyProjectionSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Variety Demand Allocation',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          _buildVarietyBar('Criollo Premium', 0.50, '170 kg (50%)', AppColors.primary),
          const SizedBox(height: 10),
          _buildVarietyBar('Trinitario Reserve', 0.35, '120 kg (35%)', AppColors.accentDark),
          const SizedBox(height: 10),
          _buildVarietyBar('Forastero Superior', 0.15, '50 kg (15%)', AppColors.success),
        ],
      ),
    );
  }

  Widget _buildVarietyBar(String label, double fraction, String amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              amount,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
