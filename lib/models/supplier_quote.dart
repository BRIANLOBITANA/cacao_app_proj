import 'package:cloud_firestore/cloud_firestore.dart';

enum QuoteStatus { requested, agreed, declined }

class SupplierQuote {
  const SupplierQuote({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.quantityG,
    required this.status,
    required this.notes,
    required this.recordedBy,
    required this.createdAt,
    this.pricePerKg,
    this.agreedAt,
    this.declineReason,
    this.agreementReference,
  });

  final String id, supplierId, supplierName, notes, recordedBy;
  final int quantityG;
  final QuoteStatus status;
  final Timestamp createdAt;
  final int? pricePerKg;
  final Timestamp? agreedAt;
  final String? declineReason, agreementReference;

  factory SupplierQuote.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data()!;
    return SupplierQuote(
      id: snapshot.id,
      supplierId: data['supplierId'] as String,
      supplierName: data['supplierName'] as String,
      quantityG: data['quantityG'] as int,
      status: QuoteStatus.values.byName(data['status'] as String),
      notes: data['notes'] as String,
      recordedBy: data['recordedBy'] as String,
      createdAt: data['createdAt'] as Timestamp,
      pricePerKg: data['pricePerKg'] as int?,
      agreedAt: data['agreedAt'] as Timestamp?,
      declineReason: data['declineReason'] as String?,
      agreementReference: data['agreementReference'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'supplierId': supplierId,
    'supplierName': supplierName,
    'quantityG': quantityG,
    'status': status.name,
    'notes': notes,
    'recordedBy': recordedBy,
    'createdAt': createdAt,
    if (pricePerKg != null) 'pricePerKg': pricePerKg,
    if (agreedAt != null) 'agreedAt': agreedAt,
    if (declineReason != null) 'declineReason': declineReason,
    if (agreementReference != null) 'agreementReference': agreementReference,
  };
}
