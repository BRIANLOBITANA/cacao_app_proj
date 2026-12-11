/// The string persisted in Firestore is independent of the Dart enum name.
abstract interface class FirestoreEnum {
  String get wireValue;
}

extension FirestoreEnumLookup<T extends FirestoreEnum> on Iterable<T> {
  T byWireValue(String value) => firstWhere(
    (entry) => entry.wireValue == value,
    orElse: () => throw FormatException('Unknown $T value: $value'),
  );
}

enum UserRole implements FirestoreEnum {
  admin('admin'),
  manager('manager'),
  procurementOfficer('procurement_officer');

  const UserRole(this.wireValue);

  String get label => switch (this) {
    admin => 'Administrator',
    manager => 'Manager',
    procurementOfficer => 'Procurement Officer',
  };

  bool get canReviewRequisitions => this == admin || this == manager;

  @override
  final String wireValue;
}

enum SettingKey implements FirestoreEnum {
  alertCoverageThreshold('alert_coverage_threshold'),
  forecastHorizonMonths('forecast_horizon_months'),
  gradeAMaxDefect('grade_a_max_defect'),
  gradeBMaxDefect('grade_b_max_defect'),
  gradeCMaxDefect('grade_c_max_defect');

  const SettingKey(this.wireValue);

  @override
  final String wireValue;
}

enum InventoryCategory implements FirestoreEnum {
  bean('bean'),
  tablea('tablea'),
  packaging('packaging');

  const InventoryCategory(this.wireValue);

  @override
  final String wireValue;
}

enum InventoryVariant implements FirestoreEnum {
  dried('dried'),
  fermented('fermented'),
  fermentedTablea('fermented_tablea'),
  regularTablea('regular_tablea'),
  pouch('pouch'),
  sticker('sticker');

  const InventoryVariant(this.wireValue);

  @override
  final String wireValue;
}

enum InventoryUnit implements FirestoreEnum {
  g('g'),
  pcs('pcs');

  const InventoryUnit(this.wireValue);

  @override
  final String wireValue;
}

enum StockMovementType implements FirestoreEnum {
  stockIn('in'),
  stockOut('out');

  const StockMovementType(this.wireValue);

  @override
  final String wireValue;
}

enum FermentationStatus implements FirestoreEnum {
  fermenting('fermenting'),
  done('done');

  const FermentationStatus(this.wireValue);

  @override
  final String wireValue;
}

enum DryingStatus implements FirestoreEnum {
  drying('drying'),
  done('done');

  const DryingStatus(this.wireValue);
  @override
  final String wireValue;
}

enum RequisitionTriggerType implements FirestoreEnum {
  lowStockAlert('low_stock_alert'),
  urgentRequest('urgent_request'),
  leanSeasonStockpile('lean_season_stockpile'),
  weeklySchedule('weekly_schedule');

  const RequisitionTriggerType(this.wireValue);

  @override
  final String wireValue;
}

enum RequisitionStatus implements FirestoreEnum {
  draft('draft'),
  submitted('submitted'),
  approved('approved'),
  denied('denied'),
  cancelled('cancelled'),
  purchased('purchased'),
  reconciled('reconciled');

  const RequisitionStatus(this.wireValue);

  @override
  final String wireValue;
}

enum ReviewDecision implements FirestoreEnum {
  approved('approved'),
  returnedForRevision('returned_for_revision'),
  cancelled('cancelled'),
  denied('denied');

  RequisitionStatus get resultingStatus => switch (this) {
    approved => RequisitionStatus.approved,
    returnedForRevision => RequisitionStatus.draft,
    cancelled => RequisitionStatus.cancelled,
    denied => RequisitionStatus.denied,
  };

  String get auditAction => switch (this) {
    approved => 'approve',
    returnedForRevision => 'return_for_revision',
    cancelled => 'cancel',
    denied => 'deny',
  };

  String get label => switch (this) {
    approved => 'Approved',
    returnedForRevision => 'Returned for revision',
    cancelled => 'Cancelled',
    denied => 'Denied',
  };

  const ReviewDecision(this.wireValue);

  @override
  final String wireValue;
}

enum AssignmentStatus implements FirestoreEnum {
  assigned('assigned'),
  issued('issued'),
  reconciled('reconciled');

  const AssignmentStatus(this.wireValue);

  @override
  final String wireValue;
}

enum SupplierGrade implements FirestoreEnum {
  a('A'),
  b('B'),
  c('C'),
  d('D');

  const SupplierGrade(this.wireValue);

  @override
  final String wireValue;
}

enum ForecastSource implements FirestoreEnum {
  calculated('calculated'),
  manual('manual');

  const ForecastSource(this.wireValue);

  @override
  final String wireValue;
}

enum SeasonType implements FirestoreEnum {
  peak('peak'),
  normal('normal'),
  lean('lean');

  const SeasonType(this.wireValue);

  @override
  final String wireValue;
}

enum StockpileAlertStatus implements FirestoreEnum {
  active('active'),
  acknowledged('acknowledged'),
  resolved('resolved');

  const StockpileAlertStatus(this.wireValue);

  @override
  final String wireValue;
}

enum AlertType implements FirestoreEnum {
  requisition('requisition'),
  lowStock('low_stock'),
  fermentation('fermentation'),
  quality('quality'),
  system('system');

  const AlertType(this.wireValue);

  @override
  final String wireValue;
}
