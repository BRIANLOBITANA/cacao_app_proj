import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// CacaoSeedWidget renders a stylized cacao seed / pod.
///
/// Flutter Concept - CustomPaint:
/// When an asset image is not yet available, CustomPaint allows developers to draw
/// vector shapes directly using the Canvas API (paths, gradients, lines, arcs).
/// This ensures crisp, high-resolution rendering at any scale.
class CacaoSeedWidget extends StatelessWidget {
  final double size;

  const CacaoSeedWidget({
    super.key,
    this.size = 140,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: Replace with assets/images/cacao_seed.png when asset is available.
    // Example: Image.asset('assets/images/cacao_seed.png', width: size, height: size);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CacaoSeedPainter(),
      ),
    );
  }
}

/// CustomPainter that renders a cacao pod shape with longitudinal ridges and warm cacao tones.
class _CacaoSeedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Save canvas state before applying transformations (tilt angle)
    canvas.save();
    // Tilt the seed slightly (-12 degrees) for an organic look
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-12 * math.pi / 180);
    canvas.translate(-center.dx, -center.dy);

    // 1. Soft warm drop shadow behind the seed
    final shadowPaint = Paint()
      ..color = AppColors.primaryDark.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    final podRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 8),
      width: w * 0.72,
      height: h * 0.88,
    );
    canvas.drawOval(podRect, shadowPaint);

    // 2. Main pod body path (pointed at ends, rounded at center)
    final podPath = Path();
    final topPoint = Offset(center.dx, h * 0.08);
    final bottomPoint = Offset(center.dx, h * 0.92);
    final leftX = center.dx - (w * 0.38);
    final rightX = center.dx + (w * 0.38);

    podPath.moveTo(topPoint.dx, topPoint.dy);
    // Right curve from top to bottom
    podPath.cubicTo(
      rightX + 6, h * 0.30,
      rightX + 4, h * 0.70,
      bottomPoint.dx, bottomPoint.dy,
    );
    // Left curve from bottom to top
    podPath.cubicTo(
      leftX - 4, h * 0.70,
      leftX - 6, h * 0.30,
      topPoint.dx, topPoint.dy,
    );
    podPath.close();

    // 3. Pod Base Gradient (rich cacao brown transitioning to warm amber-gold)
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF5C3317), // Rich cacao
          Color(0xFF3E2312), // Deep cacao brown
          Color(0xFF24130A), // Shadowed edge
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(podPath, bodyPaint);

    // 4. Longitudinal Cacao Ridges (grooves characteristic of a cacao pod)
    final ridgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accent.withValues(alpha: 0.55);

    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accentLight.withValues(alpha: 0.75);

    // Center ridge
    final centerRidge = Path()
      ..moveTo(center.dx, h * 0.12)
      ..quadraticBezierTo(center.dx + 4, center.dy, center.dx, h * 0.88);
    canvas.drawPath(centerRidge, ridgePaint);
    canvas.drawPath(centerRidge, highlightPaint);

    // Left ridge
    final leftRidge = Path()
      ..moveTo(center.dx - 4, h * 0.14)
      ..quadraticBezierTo(center.dx - (w * 0.22), center.dy, center.dx - 4, h * 0.86);
    canvas.drawPath(leftRidge, ridgePaint);

    // Right ridge
    final rightRidge = Path()
      ..moveTo(center.dx + 4, h * 0.14)
      ..quadraticBezierTo(center.dx + (w * 0.22), center.dy, center.dx + 4, h * 0.86);
    canvas.drawPath(rightRidge, ridgePaint);

    // Far left subtle contour
    final farLeftRidge = Path()
      ..moveTo(center.dx - 2, h * 0.20)
      ..quadraticBezierTo(center.dx - (w * 0.32), center.dy, center.dx - 2, h * 0.80);
    canvas.drawPath(
      farLeftRidge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.accent.withValues(alpha: 0.35),
    );

    // Far right subtle contour
    final farRightRidge = Path()
      ..moveTo(center.dx + 2, h * 0.20)
      ..quadraticBezierTo(center.dx + (w * 0.32), center.dy, center.dx + 2, h * 0.80);
    canvas.drawPath(
      farRightRidge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.accent.withValues(alpha: 0.35),
    );

    // 5. Delicate stem at the top tip
    final stemPath = Path()
      ..moveTo(topPoint.dx - 3, topPoint.dy + 4)
      ..lineTo(topPoint.dx - 4, h * 0.03)
      ..lineTo(topPoint.dx + 4, h * 0.03)
      ..lineTo(topPoint.dx + 3, topPoint.dy + 4)
      ..close();

    final stemPaint = Paint()
      ..color = const Color(0xFF4A2C17)
      ..style = PaintingStyle.fill;
    canvas.drawPath(stemPath, stemPaint);

    // 6. Natural sheen highlight on upper left curve
    final sheenPath = Path()
      ..moveTo(center.dx - (w * 0.15), h * 0.22)
      ..quadraticBezierTo(
        center.dx - (w * 0.26),
        h * 0.38,
        center.dx - (w * 0.16),
        h * 0.52,
      );
    final sheenPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawPath(sheenPath, sheenPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
