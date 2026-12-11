enum PurchaseEvidenceKind {
  cashRelease('Signed cash release'),
  supplierAcknowledgment('Signed supplier acknowledgment'),
  wetSupplierConfirmation('Signed wet pickup confirmation'),
  receipt('Purchase receipt image');

  const PurchaseEvidenceKind(this.label);
  final String label;

  String documentId(String? receiptId) =>
      this == receipt ? 'receipt-$receiptId' : name;
}
