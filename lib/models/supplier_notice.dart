enum SupplierNoticeKind {
  cashAdvance('Cash advance notice'),
  wetPickupCopy('Wet pickup copy');

  const SupplierNoticeKind(this.label);
  final String label;
}

enum SupplierContactMethod {
  call('Call'),
  text('Text message'),
  inPerson('In person');

  const SupplierContactMethod(this.label);
  final String label;
}
