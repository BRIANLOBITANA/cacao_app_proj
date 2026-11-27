import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// CabinetCard represents a physical "drawer" or "cabinet" in the cooperative's
/// central dashboard.
///
/// Flutter Concept - StatefulWidget & Interactive Animation:
/// We use a StatefulWidget to track when the user touches down on the card.
/// Flutter's [AnimatedScale] widget automatically animates between scale 1.0 (normal)
/// and 0.97 (pressed), providing instant tactile feedback without boilerplate.
class CabinetCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final Color? iconColor;
  final VoidCallback onTap;

  const CabinetCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
  });

  @override
  State<CabinetCard> createState() => _CabinetCardState();
}

class _CabinetCardState extends State<CabinetCard> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    widget.onTap();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = widget.iconColor ?? AppColors.primary;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _isPressed ? AppColors.buttonGold : AppColors.border,
              width: _isPressed ? 2.2 : 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: _isPressed ? 4 : 10,
                offset: _isPressed ? const Offset(0, 2) : const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon container with soft tinted background
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.icon,
                  size: 24,
                  color: effectiveIconColor,
                ),
              ),
              const SizedBox(width: 16),
              // Cabinet title
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Forward chevron
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppColors.textMuted.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
