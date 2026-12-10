import 'package:cacao_app_prototype/models/assignment_receipt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partial receiving leaves the correct quantity outstanding', () {
    const receipt = AssignmentReceipt(
      id: 'r1',
      receiptNo: 'OR-123',
      itemId: 'beans',
      itemName: 'Cacao beans',
      quantity: 5000,
      unitPrice: 10,
      receivedQuantity: 3000,
      lastReceivingId: 'delivery-1',
    );
    expect(receipt.remainingQuantity, 2000);
    expect(receipt.isFullyReceived, isFalse);
    expect(receipt.toFirestore()['receivedQuantity'], 3000);
    expect(receipt.toFirestore()['lastReceivingId'], 'delivery-1');
  });
}
