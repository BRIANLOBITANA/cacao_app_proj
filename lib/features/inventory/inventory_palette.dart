import 'package:material_ui/material_ui.dart';

@immutable
class InventoryPalette extends ThemeExtension<InventoryPalette> {
  const InventoryPalette({
    required this.cacao,
    required this.ft,
    required this.tb,
    required this.cream,
    required this.leaf,
    required this.sun,
    required this.rain,
  });

  final Color cacao, ft, tb, cream, leaf, sun, rain;

  static const light = InventoryPalette(
    cacao: Color(0xFF5D3A1A),
    ft: Color(0xFF4A2C17),
    tb: Color(0xFFC8A27A),
    cream: Color(0xFFF5EBDD),
    leaf: Color(0xFF4E7D4F),
    sun: Color(0xFFE9B23A),
    rain: Color(0xFF5B8DB8),
  );

  static const dark = InventoryPalette(
    cacao: Color(0xFFD8AE84),
    ft: Color(0xFFE0B38C),
    tb: Color(0xFFE2C4A3),
    cream: Color(0xFF38291F),
    leaf: Color(0xFF91C692),
    sun: Color(0xFFF3CE6E),
    rain: Color(0xFF9BC7E8),
  );

  static InventoryPalette of(BuildContext context) =>
      Theme.of(context).extension<InventoryPalette>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  InventoryPalette copyWith({
    Color? cacao,
    Color? ft,
    Color? tb,
    Color? cream,
    Color? leaf,
    Color? sun,
    Color? rain,
  }) => InventoryPalette(
    cacao: cacao ?? this.cacao,
    ft: ft ?? this.ft,
    tb: tb ?? this.tb,
    cream: cream ?? this.cream,
    leaf: leaf ?? this.leaf,
    sun: sun ?? this.sun,
    rain: rain ?? this.rain,
  );

  @override
  InventoryPalette lerp(ThemeExtension<InventoryPalette>? other, double t) {
    if (other is! InventoryPalette) return this;
    return InventoryPalette(
      cacao: Color.lerp(cacao, other.cacao, t)!,
      ft: Color.lerp(ft, other.ft, t)!,
      tb: Color.lerp(tb, other.tb, t)!,
      cream: Color.lerp(cream, other.cream, t)!,
      leaf: Color.lerp(leaf, other.leaf, t)!,
      sun: Color.lerp(sun, other.sun, t)!,
      rain: Color.lerp(rain, other.rain, t)!,
    );
  }
}
