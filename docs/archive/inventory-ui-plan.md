# Inventory UI map

The existing `InventoryScreen` combines catalog cards, low stock and fermentation chips, search/category filters, and a tools menu. Inventory uses Riverpod providers (`inventoryRepositoryProvider`, `staffProvider`, `visibleAlertsProvider`) and existing `AppSpacing`, `AppColors`, cards, and forms. The route is `/inventory` in `main.dart`; Home and entity navigation also push `InventoryScreen`.

| Current information or action | New location |
| --- | --- |
| Catalog names, quantities, status, low/out total, category, search | Summary tiles and collapsible Beans, Tablea, Packaging sections; search/filter only when the list is long |
| Item details, reorder point, pending sync, recent movements, stock adjustment, receive, full item history | Item detail reached from Summary row; movement actions remain there, history has Show more |
| Fermentation count, ready count, batch code, box, supplier, weight, receipt and variance, start/complete fermentation | Summary tile, In progress cards, batch detail and action sheet; discrepancies remain in batch detail |
| Drying runs, start and complete drying | In progress, Move beans action sheet, and existing drying forms |
| Production runs and run history | In progress and Start processing batch action; recorded runs remain accessible from History |
| Low stock and fermentation alerts, all other inventory related alerts | Alerts tab with badge; existing alert repository and target navigation |
| Counts, count history, monthly count, individual count | Start monthly count action and Inventory settings/History links to existing count screens |
| Stock in/out, tablea take out, packaging stock in | Item detail and action sheet |
| Scanning | Inventory settings |
| Reports and exports | App bar Export reports |
| Add item and reorder level | Inventory settings |
| Full inventory movements and corrections | History; item history/detail retains existing movement correction path |

Existing data limits: `InventoryItem` has a reorder level but no par level, batch provenance, or location. `ProductionRun` is recorded atomically, so there is no unfinished processing state or finish action. `DryingRun` has no due date or extension operation. `AppAlert` has `isRead` but no acknowledgement/resolution lifecycle or undo operation. The UI should show only available facts and keep unsupported actions visibly disabled with a reason. These require a separate data/business logic change to match the requested behavior exactly.
