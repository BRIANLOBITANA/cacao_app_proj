import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'scan.dart';

enum PickupOutcome {
  accepted('Accepted'),
  partiallyAccepted('Partially accepted'),
  rejected('Rejected');

  const PickupOutcome(this.label);

  final String label;
}

class PickupInspectionResult {
  const PickupInspectionResult({
    required this.totalWeightG,
    required this.rejectedWeightG,
    this.moldWeightG = 0,
    this.insectWeightG = 0,
    this.moistureIssue = false,
    this.foreignMatterWeightG = 0,
    this.replacementRequired = false,
    this.notes = '',
    this.supplierSignatureName,
    this.signatureJpeg,
  });

  static const maxInspectedWeightG = 100000000;

  final int totalWeightG;
  final int rejectedWeightG;
  final int moldWeightG;
  final int insectWeightG;
  final bool moistureIssue;
  final int foreignMatterWeightG;
  final bool replacementRequired;
  final String notes;
  final String? supplierSignatureName;
  final Uint8List? signatureJpeg;

  int get acceptedWeightG => totalWeightG - rejectedWeightG;

  PickupOutcome get outcome {
    if (rejectedWeightG == 0) return PickupOutcome.accepted;
    if (acceptedWeightG == 0) return PickupOutcome.rejected;
    return PickupOutcome.partiallyAccepted;
  }

  String? validate({int maxWeightG = maxInspectedWeightG}) {
    if (totalWeightG <= 0 ||
        totalWeightG > maxWeightG ||
        totalWeightG > maxInspectedWeightG) {
      return 'Inspected weight must be positive and within the weight limit.';
    }
    if (rejectedWeightG < 0 || rejectedWeightG > totalWeightG) {
      return 'Rejected weight must be between zero and the inspected weight.';
    }
    final defectWeights = [moldWeightG, insectWeightG, foreignMatterWeightG];
    if (defectWeights.any((weight) => weight < 0 || weight > rejectedWeightG) ||
        moldWeightG + insectWeightG + foreignMatterWeightG > rejectedWeightG) {
      return 'The combined defect weights cannot exceed the rejected weight.';
    }
    if (replacementRequired && rejectedWeightG == 0) {
      return 'A replacement requires rejected beans.';
    }
    if (notes.trim().length > 500) {
      return 'Use at most 500 characters for notes.';
    }
    final name = supplierSignatureName?.trim() ?? '';
    if (name.length > 120) {
      return 'Use at most 120 characters for the supplier name.';
    }
    final jpeg = signatureJpeg;
    if (jpeg != null) {
      if (name.isEmpty) return 'Enter the name on the signed acknowledgment.';
      return Scan.payloadError([jpeg], name, notes);
    }
    return null;
  }

  factory PickupInspectionResult.fromMap(Map<String, dynamic> data) =>
      PickupInspectionResult(
        totalWeightG: data['totalWeightG'] as int,
        rejectedWeightG: data['rejectedWeightG'] as int,
        moldWeightG: data['moldWeightG'] as int,
        insectWeightG: data['insectWeightG'] as int,
        moistureIssue: data['moistureIssue'] as bool,
        foreignMatterWeightG: data['foreignMatterWeightG'] as int,
        replacementRequired: data['replacementRequired'] as bool,
        notes: data['notes'] as String,
        supplierSignatureName: data['supplierSignatureName'] as String?,
      );

  Map<String, dynamic> toFirestore() => {
    'acceptedWeightG': acceptedWeightG,
    'rejectedWeightG': rejectedWeightG,
    'outcome': outcome.name,
    'moldWeightG': moldWeightG,
    'insectWeightG': insectWeightG,
    'moistureIssue': moistureIssue,
    'foreignMatterWeightG': foreignMatterWeightG,
    'replacementRequired': replacementRequired,
    'notes': notes.trim(),
    if (supplierSignatureName case final name? when name.trim().isNotEmpty)
      'supplierSignatureName': name.trim(),
  };
}

/// Purchase-specific fields on an inspection. Older supplier inspections
/// have no pickup details and retain their existing grading fields.
class PickupInspection {
  const PickupInspection({
    required this.requisitionId,
    required this.assignmentId,
    required this.quoteId,
    required this.consolidatorName,
    required this.result,
    this.receiptId,
    this.reinspectionOf,
    this.previousInspectionId,
    this.replacedAt,
    this.signatureScanId,
  });

  static const signatureEvidenceId = 'signature';

  final String requisitionId;
  final String assignmentId;
  final String quoteId;
  final String consolidatorName;
  final PickupInspectionResult result;
  final String? receiptId;
  final String? reinspectionOf;
  final String? previousInspectionId;
  final Timestamp? replacedAt;
  final String? signatureScanId;

  factory PickupInspection.fromMap(Map<String, dynamic> data) =>
      PickupInspection(
        requisitionId: data['requisitionId'] as String,
        assignmentId: data['assignmentId'] as String,
        quoteId: data['quoteId'] as String,
        consolidatorName: data['consolidatorName'] as String,
        result: PickupInspectionResult.fromMap(data),
        receiptId: data['receiptId'] as String?,
        reinspectionOf: data['reinspectionOf'] as String?,
        previousInspectionId: data['previousInspectionId'] as String?,
        replacedAt: data['replacedAt'] as Timestamp?,
        signatureScanId: data['signatureScanId'] as String?,
      );

  Map<String, dynamic> toFirestore() => {
    ...result.toFirestore(),
    'stage': 'pickup',
    'beanType': 'dry',
    'requisitionId': requisitionId,
    'assignmentId': assignmentId,
    'quoteId': quoteId,
    'consolidatorName': consolidatorName,
    if (receiptId != null) 'receiptId': receiptId,
    if (reinspectionOf != null) 'reinspectionOf': reinspectionOf,
    if (previousInspectionId != null)
      'previousInspectionId': previousInspectionId,
    if (replacedAt != null) 'replacedAt': replacedAt,
    if (signatureScanId != null) 'signatureScanId': signatureScanId,
  };
}
