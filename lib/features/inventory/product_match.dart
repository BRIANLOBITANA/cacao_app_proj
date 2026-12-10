import '../../models/inventory_item.dart';

/// A sized product needs matching packaging and its own sticker variant.
/// Legacy unsized catalog entries remain usable by existing production runs.
String? productionMismatch({
  required InventoryItem tablea,
  required InventoryItem pouches,
  required InventoryItem stickers,
  required int tableaCount,
  required int pouchCount,
  required int stickerCount,
}) {
  if (tablea.sizeG == null && pouches.sizeG == null && stickers.sizeG == null) {
    return null;
  }
  if (tablea.sizeG != 75 && tablea.sizeG != 120) {
    return 'Finished tablea must be 75 g or 120 g.';
  }
  if (pouches.sizeG != tablea.sizeG || stickers.sizeG != tablea.sizeG) {
    return 'Choose packaging and stickers for the finished product size.';
  }
  if (stickers.productVariant != tablea.variant) {
    return 'Choose the sticker for this tablea type.';
  }
  if (tableaCount != pouchCount || tableaCount != stickerCount) {
    return 'Use one pouch and one sticker per finished piece.';
  }
  return null;
}
