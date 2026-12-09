import 'package:material_ui/material_ui.dart';

abstract final class AppSpacing {
  static const small = 8.0;
  static const medium = 16.0;
  static const page = EdgeInsets.symmetric(horizontal: 18, vertical: medium);
  static const inset = EdgeInsets.all(medium);
  static const gap = SizedBox(height: medium);
  static const smallGap = SizedBox(height: small);
}
