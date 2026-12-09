import '../../models/firestore_enums.dart';
import '../../models/requisition_item.dart';
import '../../models/assignment_receipt.dart';

String triggerLabel(RequisitionTriggerType trigger) => switch (trigger) {
  RequisitionTriggerType.lowStockAlert => 'Low stock alert',
  RequisitionTriggerType.urgentRequest => 'Urgent request',
  RequisitionTriggerType.leanSeasonStockpile => 'Lean season stockpile',
  RequisitionTriggerType.weeklySchedule => 'Weekly schedule',
};

String dateLabel(DateTime day) =>
    '${day.year}-${twoDigits(day.month)}-${twoDigits(day.day)}';
String twoDigits(int number) => number.toString().padLeft(2, '0');

int? parseCentavos(String value) {
  final parts = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(value.trim());
  if (parts == null) return null;
  return int.tryParse('${parts[1]}${(parts[2] ?? '').padRight(2, '0')}');
}

String decimalPesos(int centavos) =>
    '${centavos ~/ 100}.${twoDigits(centavos % 100)}';
String pesos(int centavos) => '₱${decimalPesos(centavos)}';
BigInt lineAmount(RequisitionItem line) =>
    BigInt.from(line.quantityRequested) * BigInt.from(line.estimatedUnitPrice);
String amountPesos(BigInt cents) {
  final hundred = BigInt.from(100);
  return '₱${cents ~/ hundred}.${twoDigits((cents % hundred).toInt())}';
}

BigInt receiptAmount(AssignmentReceipt line) =>
    BigInt.from(line.quantity) * BigInt.from(line.unitPrice);
BigInt receiptTotal(Iterable<AssignmentReceipt> lines) =>
    lines.fold(BigInt.zero, (total, line) => total + receiptAmount(line));
BigInt cashDifference(
  int amountIssued,
  Iterable<AssignmentReceipt> lines,
  int amountReturned,
) =>
    BigInt.from(amountIssued) -
    receiptTotal(lines) -
    BigInt.from(amountReturned);
String signedAmountPesos(BigInt cents) =>
    cents < BigInt.zero ? '-${amountPesos(-cents)}' : amountPesos(cents);
