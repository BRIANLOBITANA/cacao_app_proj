import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cacao_seed_widget.dart';

class PinPalette {
  PinPalette(BuildContext context)
    : dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  final bool dark;
  Color get background => dark ? const Color(0xFF171512) : Colors.white;
  Color get foreground =>
      dark ? const Color(0xFFF5EEE5) : AppColors.textPrimary;
  Color get muted => dark ? const Color(0xFFB6ADA3) : AppColors.textMuted;
  Color get key => dark ? const Color(0xFF35312D) : const Color(0xFFF1F0EF);
  Color get empty => dark ? const Color(0xFF69625B) : const Color(0xFFD1D1D1);
  Color get link => dark ? AppColors.accentLight : AppColors.primaryLight;
  Color get error => dark ? const Color(0xFFFF8577) : AppColors.alert;
}

class PinBrand extends StatelessWidget {
  const PinBrand({super.key, required this.palette, this.size = 72});
  final PinPalette palette;
  final double size;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      CacaoSeedWidget(size: size),
      const SizedBox(height: 3),
      Text(
        'TSAMSI',
        style: TextStyle(
          color: palette.link,
          fontSize: 23,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
        ),
      ),
    ],
  );
}

class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    required this.palette,
    this.wrong = false,
    this.offset = 0,
  });
  final int length, filled;
  final PinPalette palette;
  final bool wrong;
  final double offset;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$filled of $length PIN digits entered',
    child: Transform.translate(
      offset: Offset(offset, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: wrong
                      ? palette.error
                      : index < filled
                      ? palette.foreground
                      : palette.empty,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.palette,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.enabled,
    required this.keySize,
  });
  final PinPalette palette;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace, onClear;
  final bool enabled;
  final double keySize;
  @override
  Widget build(BuildContext context) {
    final cellWidth = keySize + 20;
    return SizedBox(
      width: cellWidth * 3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            ['', '0', 'back'],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final value in row)
                    SizedBox(
                      width: cellWidth,
                      height: keySize,
                      child: Center(
                        child: value.isEmpty
                            ? const SizedBox.shrink()
                            : value == 'back'
                            ? Tooltip(
                                message: 'Backspace, long press to clear',
                                child: InkWell(
                                  onTap: enabled ? onBackspace : null,
                                  onLongPress: enabled ? onClear : null,
                                  child: SizedBox(
                                    width: keySize,
                                    height: keySize,
                                    child: Icon(Icons.backspace_outlined, color: palette.foreground, size: 28),
                                  ),
                                ),
                              )
                            : Material(
                                color: palette.key,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: enabled
                                      ? () {
                                          onDigit(value);
                                        }
                                      : null,
                                  child: SizedBox(
                                    width: keySize,
                                    height: keySize,
                                    child: Center(
                                      child: Text(
                                        value,
                                        style: TextStyle(
                                          color: palette.foreground,
                                          fontSize: keySize * .44,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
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
}

String maskedEmail(String? email) {
  if (email == null || !email.contains('@')) return 'Staff member';
  final pieces = email.split('@');
  return '${pieces.first.isEmpty ? '*' : pieces.first[0]}****@${pieces.sublist(1).join('@')}';
}
