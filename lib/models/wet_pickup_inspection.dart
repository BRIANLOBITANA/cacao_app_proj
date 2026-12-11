class WetPickupWeights {
  const WetPickupWeights({
    required this.goodPodWeightG,
    required this.defectivePodWeightG,
    required this.hiddenDefectWeightG,
    required this.extractedBeanWeightG,
  });

  static const maxPodWeightG = 100000000;

  // The first two weights are measured before opening the initially good pods.
  final int goodPodWeightG;
  final int defectivePodWeightG;
  final int hiddenDefectWeightG;
  final int extractedBeanWeightG;

  int get totalWeightG => goodPodWeightG + defectivePodWeightG;
  int get adjustedGoodWeightG => goodPodWeightG - hiddenDefectWeightG;
  int get defectiveWeightG => defectivePodWeightG + hiddenDefectWeightG;

  String? validate() {
    if (goodPodWeightG < 0 ||
        defectivePodWeightG < 0 ||
        goodPodWeightG > maxPodWeightG ||
        defectivePodWeightG > maxPodWeightG ||
        totalWeightG <= 0 ||
        totalWeightG > maxPodWeightG) {
      return 'Enter nonnegative pod weights with a positive total up to 100,000 kg.';
    }
    if (hiddenDefectWeightG < 0 || hiddenDefectWeightG > goodPodWeightG) {
      return 'Hidden defects must be between zero and the initially good pod weight.';
    }
    if (extractedBeanWeightG <= 0 ||
        extractedBeanWeightG > adjustedGoodWeightG) {
      return 'Extracted beans must weigh more than zero and fit within the remaining good pod weight.';
    }
    return null;
  }

  factory WetPickupWeights.fromMap(Map<String, dynamic> data) =>
      WetPickupWeights(
        goodPodWeightG: data['goodPodWeightG'] as int,
        defectivePodWeightG: data['defectivePodWeightG'] as int,
        hiddenDefectWeightG: data['hiddenDefectWeightG'] as int,
        extractedBeanWeightG: data['extractedBeanWeightG'] as int,
      );

  Map<String, dynamic> toFirestore() => {
    'goodPodWeightG': goodPodWeightG,
    'defectivePodWeightG': defectivePodWeightG,
    'hiddenDefectWeightG': hiddenDefectWeightG,
    'extractedBeanWeightG': extractedBeanWeightG,
  };
}

class WetPickupInspection {
  const WetPickupInspection({
    required this.requisitionId,
    required this.assignmentId,
    required this.consolidatorName,
    required this.weights,
    this.wetLineId,
    this.receiptId,
  });

  final String requisitionId;
  final String assignmentId;
  final String consolidatorName;
  final WetPickupWeights weights;
  final String? wetLineId;
  final String? receiptId;

  factory WetPickupInspection.fromMap(Map<String, dynamic> data) =>
      WetPickupInspection(
        requisitionId: data['requisitionId'] as String,
        assignmentId: data['assignmentId'] as String,
        consolidatorName: data['consolidatorName'] as String,
        weights: WetPickupWeights.fromMap(data),
        wetLineId: data['wetLineId'] as String?,
        receiptId: data['receiptId'] as String?,
      );

  Map<String, dynamic> toFirestore() => {
    'stage': 'pickup',
    'beanType': 'wet',
    'requisitionId': requisitionId,
    'assignmentId': assignmentId,
    'consolidatorName': consolidatorName,
    if (wetLineId != null) 'wetLineId': wetLineId,
    if (receiptId != null) 'receiptId': receiptId,
    ...weights.toFirestore(),
  };
}
