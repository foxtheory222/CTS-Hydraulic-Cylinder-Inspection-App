import 'package:uuid/uuid.dart';

const criticalWarningText =
    'Critical / Out of Service condition identified. Lockout/Tagout required. Unit must not be operated until corrective action is complete.';

const fixedPurposeText =
    'The purpose of this inspection is to evaluate the condition of the hydraulic cylinder, determine the extent of wear or damage, identify probable causes of failure, and provide recommendations for corrective action and future prevention.';

enum InspectionStatus { draft, complete, emailed }

enum ConditionRating { satisfactory, monitor, unsatisfactory, critical }

enum MeasurementResult { pass, monitor, fail, critical, notApplicable }

enum ConclusionDecision { serviceable, repairable, beyondEconomicalRepair }

enum SignatureType { technician, client }

extension InspectionStatusLabel on InspectionStatus {
  String get label => switch (this) {
    InspectionStatus.draft => 'Draft',
    InspectionStatus.complete => 'Complete',
    InspectionStatus.emailed => 'Emailed',
  };
}

extension ConditionRatingLabel on ConditionRating {
  String get label => switch (this) {
    ConditionRating.satisfactory => 'Satisfactory / Pass',
    ConditionRating.monitor => 'Monitor / At Risk',
    ConditionRating.unsatisfactory => 'Unsatisfactory / Fail',
    ConditionRating.critical => 'Critical / Out of Service',
  };

  bool get isFlagged => this != ConditionRating.satisfactory;
}

extension MeasurementResultLabel on MeasurementResult {
  String get label => switch (this) {
    MeasurementResult.pass => 'Pass',
    MeasurementResult.monitor => 'Monitor',
    MeasurementResult.fail => 'Fail',
    MeasurementResult.critical => 'Critical',
    MeasurementResult.notApplicable => 'N/A / Not Measured',
  };

  bool get createsAction =>
      this == MeasurementResult.fail || this == MeasurementResult.critical;
}

extension ConclusionDecisionLabel on ConclusionDecision {
  String get label => switch (this) {
    ConclusionDecision.serviceable => 'Serviceable',
    ConclusionDecision.repairable => 'Repairable',
    ConclusionDecision.beyondEconomicalRepair => 'Beyond Economical Repair',
  };

  bool get isBeyondEconomicalRepair =>
      this == ConclusionDecision.beyondEconomicalRepair;
}

class CylinderInspection {
  CylinderInspection({
    required this.id,
    required this.documentNumber,
    required this.createdAt,
    required this.updatedAt,
    required this.inspectionDateTime,
    this.status = InspectionStatus.draft,
    this.clientName = '',
    this.projectMachine = '',
    this.workOrderNumber = '',
    this.customerReference = '',
    this.assetEquipmentName = '',
    this.locationSite = '',
    this.technicianName = '',
    this.servicingShop = '',
    this.completedAt,
    this.emailedAt,
    this.cylinderType = '',
    this.cylinderSerialNumber = '',
    this.purposeNotes = '',
    this.finalConclusion,
    this.conclusionExplanation = '',
    this.criticalAcknowledged = false,
    this.clientSignatureSkipped = false,
    this.clientSignatureSkipReason = '',
    this.generatedPdfPath,
    EquipmentDetails? equipmentDetails,
    FailureAnalysis? failureAnalysis,
    List<VisualFinding>? visualFindings,
    List<MeasurementObservation>? measurements,
    List<InspectionPhoto>? photos,
    List<PhotoPrompt>? photoPrompts,
    List<RecommendedRepair>? recommendedRepairs,
    List<PreventativeRecommendation>? preventativeRecommendations,
    List<String>? customPreventativeRecommendations,
    List<ActionItem>? actionItems,
    List<SignatureRecord>? signatures,
  }) : equipmentDetails =
           equipmentDetails ?? EquipmentDetails(inspectionId: id),
       failureAnalysis = failureAnalysis ?? FailureAnalysis(inspectionId: id),
       visualFindings = visualFindings ?? <VisualFinding>[],
       measurements = measurements ?? <MeasurementObservation>[],
       photos = photos ?? <InspectionPhoto>[],
       photoPrompts = photoPrompts ?? <PhotoPrompt>[],
       recommendedRepairs = recommendedRepairs ?? <RecommendedRepair>[],
       preventativeRecommendations =
           preventativeRecommendations ?? <PreventativeRecommendation>[],
       customPreventativeRecommendations =
           customPreventativeRecommendations ?? <String>[],
       actionItems = actionItems ?? <ActionItem>[],
       signatures = signatures ?? <SignatureRecord>[];

  final String id;
  final String documentNumber;
  InspectionStatus status;
  String clientName;
  String projectMachine;
  String workOrderNumber;
  String customerReference;
  String assetEquipmentName;
  String locationSite;
  String technicianName;
  String servicingShop;
  DateTime inspectionDateTime;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? completedAt;
  DateTime? emailedAt;
  String cylinderType;
  String cylinderSerialNumber;
  String purposeNotes;
  ConclusionDecision? finalConclusion;
  String conclusionExplanation;
  bool criticalAcknowledged;
  bool clientSignatureSkipped;
  String clientSignatureSkipReason;
  String? generatedPdfPath;
  EquipmentDetails equipmentDetails;
  FailureAnalysis failureAnalysis;
  List<VisualFinding> visualFindings;
  List<MeasurementObservation> measurements;
  List<InspectionPhoto> photos;
  List<PhotoPrompt> photoPrompts;
  List<RecommendedRepair> recommendedRepairs;
  List<PreventativeRecommendation> preventativeRecommendations;
  List<String> customPreventativeRecommendations;
  List<ActionItem> actionItems;
  List<SignatureRecord> signatures;

  bool get isBeyondEconomicalRepair =>
      finalConclusion == ConclusionDecision.beyondEconomicalRepair;

  int get flaggedFindingCount =>
      visualFindings.where((finding) => finding.isFlagged).length +
      measurements
          .where((measurement) => measurement.result.createsAction)
          .length;

  int get atRiskCount => visualFindings
      .where((finding) => finding.conditionRating == ConditionRating.monitor)
      .length;

  int get unsatisfactoryCount => visualFindings
      .where(
        (finding) => finding.conditionRating == ConditionRating.unsatisfactory,
      )
      .length;

  int get criticalCount =>
      visualFindings
          .where(
            (finding) => finding.conditionRating == ConditionRating.critical,
          )
          .length +
      measurements
          .where(
            (measurement) => measurement.result == MeasurementResult.critical,
          )
          .length;

  int get repairCount =>
      recommendedRepairs.where((repair) => repair.selected).length;

  SignatureRecord? signatureFor(SignatureType type) {
    for (final signature in signatures.reversed) {
      if (signature.type == type) return signature;
    }
    return null;
  }

  List<InspectionPhoto> photosFor(String sectionKey, String itemKey) => photos
      .where(
        (photo) => photo.sectionKey == sectionKey && photo.itemKey == itemKey,
      )
      .toList();

  Map<String, dynamic> toJson() => {
    'id': id,
    'documentNumber': documentNumber,
    'status': status.name,
    'clientName': clientName,
    'projectMachine': projectMachine,
    'workOrderNumber': workOrderNumber,
    'customerReference': customerReference,
    'assetEquipmentName': assetEquipmentName,
    'locationSite': locationSite,
    'technicianName': technicianName,
    'servicingShop': servicingShop,
    'inspectionDateTime': inspectionDateTime.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'emailedAt': emailedAt?.toIso8601String(),
    'cylinderType': cylinderType,
    'cylinderSerialNumber': cylinderSerialNumber,
    'purposeNotes': purposeNotes,
    'finalConclusion': finalConclusion?.name,
    'conclusionExplanation': conclusionExplanation,
    'isBeyondEconomicalRepair': isBeyondEconomicalRepair,
    'criticalAcknowledged': criticalAcknowledged,
    'clientSignatureSkipped': clientSignatureSkipped,
    'clientSignatureSkipReason': clientSignatureSkipReason,
    'generatedPdfPath': generatedPdfPath,
    'equipmentDetails': equipmentDetails.toJson(),
    'visualFindings': visualFindings.map((item) => item.toJson()).toList(),
    'measurements': measurements.map((item) => item.toJson()).toList(),
    'failureAnalysis': failureAnalysis.toJson(),
    'photos': photos.map((item) => item.toJson()).toList(),
    'photoPrompts': photoPrompts.map((item) => item.toJson()).toList(),
    'recommendedRepairs': recommendedRepairs
        .map((item) => item.toJson())
        .toList(),
    'preventativeRecommendations': preventativeRecommendations
        .map((item) => item.toJson())
        .toList(),
    'customPreventativeRecommendations': customPreventativeRecommendations,
    'actionItems': actionItems.map((item) => item.toJson()).toList(),
    'signatures': signatures.map((item) => item.toJson()).toList(),
  };

  factory CylinderInspection.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    return CylinderInspection(
      id: id,
      documentNumber: json['documentNumber'] as String,
      status: _enumValue(
        InspectionStatus.values,
        json['status'] as String?,
        InspectionStatus.draft,
      ),
      clientName: json['clientName'] as String? ?? '',
      projectMachine: json['projectMachine'] as String? ?? '',
      workOrderNumber: json['workOrderNumber'] as String? ?? '',
      customerReference: json['customerReference'] as String? ?? '',
      assetEquipmentName: json['assetEquipmentName'] as String? ?? '',
      locationSite: json['locationSite'] as String? ?? '',
      technicianName: json['technicianName'] as String? ?? '',
      servicingShop: json['servicingShop'] as String? ?? '',
      inspectionDateTime: _date(json['inspectionDateTime']) ?? DateTime.now(),
      createdAt: _date(json['createdAt']) ?? DateTime.now(),
      updatedAt: _date(json['updatedAt']) ?? DateTime.now(),
      completedAt: _date(json['completedAt']),
      emailedAt: _date(json['emailedAt']),
      cylinderType: json['cylinderType'] as String? ?? '',
      cylinderSerialNumber: json['cylinderSerialNumber'] as String? ?? '',
      purposeNotes: json['purposeNotes'] as String? ?? '',
      finalConclusion: _enumValueOrNull(
        ConclusionDecision.values,
        json['finalConclusion'] as String?,
      ),
      conclusionExplanation: json['conclusionExplanation'] as String? ?? '',
      criticalAcknowledged: json['criticalAcknowledged'] as bool? ?? false,
      clientSignatureSkipped: json['clientSignatureSkipped'] as bool? ?? false,
      clientSignatureSkipReason:
          json['clientSignatureSkipReason'] as String? ?? '',
      generatedPdfPath: json['generatedPdfPath'] as String?,
      equipmentDetails: EquipmentDetails.fromJson(
        Map<String, dynamic>.from(json['equipmentDetails'] as Map? ?? {}),
        fallbackInspectionId: id,
      ),
      visualFindings: _list(json['visualFindings'])
          .map((item) => VisualFinding.fromJson(item, fallbackInspectionId: id))
          .toList(),
      measurements: _list(json['measurements'])
          .map(
            (item) =>
                MeasurementObservation.fromJson(item, fallbackInspectionId: id),
          )
          .toList(),
      failureAnalysis: FailureAnalysis.fromJson(
        Map<String, dynamic>.from(json['failureAnalysis'] as Map? ?? {}),
        fallbackInspectionId: id,
      ),
      photos: _list(json['photos'])
          .map(
            (item) => InspectionPhoto.fromJson(item, fallbackInspectionId: id),
          )
          .toList(),
      photoPrompts: _list(json['photoPrompts'])
          .map((item) => PhotoPrompt.fromJson(item, fallbackInspectionId: id))
          .toList(),
      recommendedRepairs: _list(json['recommendedRepairs'])
          .map(
            (item) =>
                RecommendedRepair.fromJson(item, fallbackInspectionId: id),
          )
          .toList(),
      preventativeRecommendations: _list(json['preventativeRecommendations'])
          .map(
            (item) => PreventativeRecommendation.fromJson(
              item,
              fallbackInspectionId: id,
            ),
          )
          .toList(),
      customPreventativeRecommendations:
          (json['customPreventativeRecommendations'] as List? ?? [])
              .map((item) => item.toString())
              .toList(),
      actionItems: _list(json['actionItems'])
          .map((item) => ActionItem.fromJson(item, fallbackInspectionId: id))
          .toList(),
      signatures: _list(json['signatures'])
          .map(
            (item) => SignatureRecord.fromJson(item, fallbackInspectionId: id),
          )
          .toList(),
    );
  }
}

class EquipmentDetails {
  EquipmentDetails({
    required this.inspectionId,
    this.cylinderType = '',
    this.boreSize = '',
    this.boreSizeUnit = 'mm',
    this.rodDiameter = '',
    this.rodDiameterUnit = 'mm',
    this.strokeLength = '',
    this.strokeLengthUnit = 'mm',
    this.workingPressure = '',
    this.pressureUnit = 'bar',
    this.oemManufacturer = '',
    this.machineApplication = '',
    this.cylinderSerialNumber = '',
    this.clevisAndBearings = '',
  });

  final String inspectionId;
  String cylinderType;
  String boreSize;
  String boreSizeUnit;
  String rodDiameter;
  String rodDiameterUnit;
  String strokeLength;
  String strokeLengthUnit;
  String workingPressure;
  String pressureUnit;
  String oemManufacturer;
  String machineApplication;
  String cylinderSerialNumber;
  String clevisAndBearings;

  Map<String, dynamic> toJson() => {
    'inspectionId': inspectionId,
    'cylinderType': cylinderType,
    'boreSize': boreSize,
    'boreSizeUnit': boreSizeUnit,
    'rodDiameter': rodDiameter,
    'rodDiameterUnit': rodDiameterUnit,
    'strokeLength': strokeLength,
    'strokeLengthUnit': strokeLengthUnit,
    'workingPressure': workingPressure,
    'pressureUnit': pressureUnit,
    'oemManufacturer': oemManufacturer,
    'machineApplication': machineApplication,
    'cylinderSerialNumber': cylinderSerialNumber,
    'clevisAndBearings': clevisAndBearings,
  };

  factory EquipmentDetails.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => EquipmentDetails(
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    cylinderType: json['cylinderType'] as String? ?? '',
    boreSize: json['boreSize'] as String? ?? '',
    boreSizeUnit: json['boreSizeUnit'] as String? ?? 'mm',
    rodDiameter: json['rodDiameter'] as String? ?? '',
    rodDiameterUnit: json['rodDiameterUnit'] as String? ?? 'mm',
    strokeLength: json['strokeLength'] as String? ?? '',
    strokeLengthUnit: json['strokeLengthUnit'] as String? ?? 'mm',
    workingPressure: json['workingPressure'] as String? ?? '',
    pressureUnit: json['pressureUnit'] as String? ?? 'bar',
    oemManufacturer: json['oemManufacturer'] as String? ?? '',
    machineApplication: json['machineApplication'] as String? ?? '',
    cylinderSerialNumber: json['cylinderSerialNumber'] as String? ?? '',
    clevisAndBearings: json['clevisAndBearings'] as String? ?? '',
  );
}

class VisualFinding {
  VisualFinding({
    required this.inspectionId,
    required this.category,
    required this.itemKey,
    required this.itemLabel,
    this.conditionRating,
    this.comment = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  final String inspectionId;
  final String category;
  final String itemKey;
  final String itemLabel;
  ConditionRating? conditionRating;
  String comment;
  DateTime createdAt;
  DateTime updatedAt;

  bool get isFlagged => conditionRating?.isFlagged ?? false;

  Map<String, dynamic> toJson() => {
    'inspectionId': inspectionId,
    'category': category,
    'itemKey': itemKey,
    'itemLabel': itemLabel,
    'conditionRating': conditionRating?.name,
    'comment': comment,
    'isFlagged': isFlagged,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory VisualFinding.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => VisualFinding(
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    category: json['category'] as String? ?? '',
    itemKey: json['itemKey'] as String? ?? '',
    itemLabel: json['itemLabel'] as String? ?? '',
    conditionRating: _enumValueOrNull(
      ConditionRating.values,
      json['conditionRating'] as String?,
    ),
    comment: json['comment'] as String? ?? '',
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
    updatedAt: _date(json['updatedAt']) ?? DateTime.now(),
  );
}

class MeasurementObservation {
  MeasurementObservation({
    required this.inspectionId,
    required this.itemKey,
    required this.itemLabel,
    this.measuredValue = '',
    this.unit = 'mm',
    this.toleranceSpec = '',
    this.result = MeasurementResult.notApplicable,
    this.notes = '',
    this.isNA = false,
    this.isNotMeasured = false,
  });

  final String inspectionId;
  final String itemKey;
  final String itemLabel;
  String measuredValue;
  String unit;
  String toleranceSpec;
  MeasurementResult result;
  String notes;
  bool isNA;
  bool isNotMeasured;

  bool get isSatisfied {
    if (result == MeasurementResult.notApplicable) {
      // The default result is N/A so the UI can represent an unselected row
      // without adding a nullable migration. It only counts after the operator
      // explicitly chooses N/A, which sets both flags.
      return isNA || isNotMeasured;
    }
    return measuredValue.trim().isNotEmpty && toleranceSpec.trim().isNotEmpty;
  }

  Map<String, dynamic> toJson() => {
    'inspectionId': inspectionId,
    'itemKey': itemKey,
    'itemLabel': itemLabel,
    'measuredValue': measuredValue,
    'unit': unit,
    'toleranceSpec': toleranceSpec,
    'result': result.name,
    'notes': notes,
    'isNA': isNA,
    'isNotMeasured': isNotMeasured,
  };

  factory MeasurementObservation.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => MeasurementObservation(
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    itemKey: json['itemKey'] as String? ?? '',
    itemLabel: json['itemLabel'] as String? ?? '',
    measuredValue: json['measuredValue'] as String? ?? '',
    unit: json['unit'] as String? ?? 'mm',
    toleranceSpec: json['toleranceSpec'] as String? ?? '',
    result: _enumValue(
      MeasurementResult.values,
      json['result'] as String?,
      MeasurementResult.notApplicable,
    ),
    notes: json['notes'] as String? ?? '',
    isNA: json['isNA'] as bool? ?? false,
    isNotMeasured: json['isNotMeasured'] as bool? ?? false,
  );
}

class FailureAnalysis {
  FailureAnalysis({
    required this.inspectionId,
    this.observedFailure = '',
    List<String>? selectedCauses,
    List<String>? customCauses,
    this.probablePrimaryCause = '',
    this.technicalAnalysisSummary = '',
  }) : selectedCauses = selectedCauses ?? <String>[],
       customCauses = customCauses ?? <String>[];

  final String inspectionId;
  String observedFailure;
  List<String> selectedCauses;
  List<String> customCauses;
  String probablePrimaryCause;
  String technicalAnalysisSummary;

  Map<String, dynamic> toJson() => {
    'inspectionId': inspectionId,
    'observedFailure': observedFailure,
    'selectedCauses': selectedCauses,
    'customCauses': customCauses,
    'probablePrimaryCause': probablePrimaryCause,
    'technicalAnalysisSummary': technicalAnalysisSummary,
  };

  factory FailureAnalysis.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => FailureAnalysis(
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    observedFailure: json['observedFailure'] as String? ?? '',
    selectedCauses: (json['selectedCauses'] as List? ?? [])
        .map((item) => item.toString())
        .toList(),
    customCauses: (json['customCauses'] as List? ?? [])
        .map((item) => item.toString())
        .toList(),
    probablePrimaryCause: json['probablePrimaryCause'] as String? ?? '',
    technicalAnalysisSummary: json['technicalAnalysisSummary'] as String? ?? '',
  );
}

class InspectionPhoto {
  InspectionPhoto({
    String? id,
    required this.inspectionId,
    required this.sectionKey,
    required this.itemKey,
    required this.filePath,
    this.caption = '',
    DateTime? capturedAt,
    this.sortOrder = 0,
  }) : id = id ?? const Uuid().v4(),
       capturedAt = capturedAt ?? DateTime.now();

  final String id;
  final String inspectionId;
  final String sectionKey;
  final String itemKey;
  final String filePath;
  String caption;
  DateTime capturedAt;
  int sortOrder;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inspectionId': inspectionId,
    'sectionKey': sectionKey,
    'itemKey': itemKey,
    'filePath': filePath,
    'caption': caption,
    'capturedAt': capturedAt.toIso8601String(),
    'sortOrder': sortOrder,
  };

  factory InspectionPhoto.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => InspectionPhoto(
    id: json['id'] as String?,
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    sectionKey: json['sectionKey'] as String? ?? '',
    itemKey: json['itemKey'] as String? ?? '',
    filePath: json['filePath'] as String? ?? '',
    caption: json['caption'] as String? ?? '',
    capturedAt: _date(json['capturedAt']) ?? DateTime.now(),
    sortOrder: json['sortOrder'] as int? ?? 0,
  );
}

class PhotoPrompt {
  PhotoPrompt({
    required this.inspectionId,
    required this.itemKey,
    required this.label,
    this.applicable = true,
  });

  final String inspectionId;
  final String itemKey;
  final String label;
  bool applicable;

  Map<String, dynamic> toJson() => {
    'inspectionId': inspectionId,
    'itemKey': itemKey,
    'label': label,
    'applicable': applicable,
  };

  factory PhotoPrompt.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => PhotoPrompt(
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    itemKey: json['itemKey'] as String? ?? '',
    label: json['label'] as String? ?? '',
    applicable: json['applicable'] as bool? ?? true,
  );
}

class RecommendedRepair {
  RecommendedRepair({
    String? id,
    required this.inspectionId,
    required this.repairType,
    this.customRepairText = '',
    this.notes = '',
    this.selected = false,
    DateTime? createdAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  final String id;
  final String inspectionId;
  final String repairType;
  String customRepairText;
  String notes;
  bool selected;
  DateTime createdAt;

  String get displayText =>
      repairType == 'Custom' && customRepairText.trim().isNotEmpty
      ? customRepairText
      : repairType;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inspectionId': inspectionId,
    'repairType': repairType,
    'customRepairText': customRepairText,
    'notes': notes,
    'selected': selected,
    'createdAt': createdAt.toIso8601String(),
  };

  factory RecommendedRepair.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => RecommendedRepair(
    id: json['id'] as String?,
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    repairType: json['repairType'] as String? ?? '',
    customRepairText: json['customRepairText'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    selected: json['selected'] as bool? ?? false,
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
  );
}

class PreventativeRecommendation {
  PreventativeRecommendation({
    String? id,
    required this.inspectionId,
    required this.text,
    this.isStandard = true,
    this.isIncluded = true,
    DateTime? createdAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  final String id;
  final String inspectionId;
  String text;
  bool isStandard;
  bool isIncluded;
  DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inspectionId': inspectionId,
    'text': text,
    'isStandard': isStandard,
    'isIncluded': isIncluded,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PreventativeRecommendation.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => PreventativeRecommendation(
    id: json['id'] as String?,
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    text: json['text'] as String? ?? '',
    isStandard: json['isStandard'] as bool? ?? true,
    isIncluded: json['isIncluded'] as bool? ?? true,
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
  );
}

class ActionItem {
  ActionItem({
    String? id,
    required this.inspectionId,
    required this.sourceSectionKey,
    required this.sourceItemKey,
    required this.title,
    required this.description,
    required this.sourceCondition,
    this.isAutoGenerated = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  final String id;
  final String inspectionId;
  final String sourceSectionKey;
  final String sourceItemKey;
  String title;
  String description;
  String sourceCondition;
  bool isAutoGenerated;
  DateTime createdAt;
  DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inspectionId': inspectionId,
    'sourceSectionKey': sourceSectionKey,
    'sourceItemKey': sourceItemKey,
    'title': title,
    'description': description,
    'sourceCondition': sourceCondition,
    'isAutoGenerated': isAutoGenerated,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ActionItem.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => ActionItem(
    id: json['id'] as String?,
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    sourceSectionKey: json['sourceSectionKey'] as String? ?? '',
    sourceItemKey: json['sourceItemKey'] as String? ?? '',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    sourceCondition: json['sourceCondition'] as String? ?? '',
    isAutoGenerated: json['isAutoGenerated'] as bool? ?? true,
    createdAt: _date(json['createdAt']) ?? DateTime.now(),
    updatedAt: _date(json['updatedAt']) ?? DateTime.now(),
  );
}

class SignatureRecord {
  SignatureRecord({
    String? id,
    required this.inspectionId,
    required this.type,
    required this.printedName,
    this.titlePosition = '',
    required this.signatureFilePath,
    DateTime? signedAt,
  }) : id = id ?? const Uuid().v4(),
       signedAt = signedAt ?? DateTime.now();

  final String id;
  final String inspectionId;
  final SignatureType type;
  String printedName;
  String titlePosition;
  final String signatureFilePath;
  DateTime signedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'inspectionId': inspectionId,
    'type': type.name,
    'printedName': printedName,
    'titlePosition': titlePosition,
    'signatureFilePath': signatureFilePath,
    'signedAt': signedAt.toIso8601String(),
  };

  factory SignatureRecord.fromJson(
    Map<String, dynamic> json, {
    required String fallbackInspectionId,
  }) => SignatureRecord(
    id: json['id'] as String?,
    inspectionId: json['inspectionId'] as String? ?? fallbackInspectionId,
    type: _enumValue(
      SignatureType.values,
      json['type'] as String?,
      SignatureType.technician,
    ),
    printedName: json['printedName'] as String? ?? '',
    titlePosition: json['titlePosition'] as String? ?? '',
    signatureFilePath: json['signatureFilePath'] as String? ?? '',
    signedAt: _date(json['signedAt']) ?? DateTime.now(),
  );
}

class EmailRecipient {
  EmailRecipient({
    String? id,
    required this.email,
    this.clientName = '',
    DateTime? lastUsedAt,
    this.usageCount = 0,
  }) : id = id ?? const Uuid().v4(),
       lastUsedAt = lastUsedAt ?? DateTime.now();

  final String id;
  String email;
  String clientName;
  DateTime lastUsedAt;
  int usageCount;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'clientName': clientName,
    'lastUsedAt': lastUsedAt.toIso8601String(),
    'usageCount': usageCount,
  };

  factory EmailRecipient.fromJson(Map<String, dynamic> json) => EmailRecipient(
    id: json['id'] as String?,
    email: json['email'] as String? ?? '',
    clientName: json['clientName'] as String? ?? '',
    lastUsedAt: _date(json['lastUsedAt']) ?? DateTime.now(),
    usageCount: json['usageCount'] as int? ?? 0,
  );
}

T _enumValue<T extends Enum>(List<T> values, String? name, T fallback) =>
    _enumValueOrNull(values, name) ?? fallback;

T? _enumValueOrNull<T extends Enum>(List<T> values, String? name) {
  if (name == null || name.isEmpty) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

DateTime? _date(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

List<Map<String, dynamic>> _list(Object? value) {
  if (value is! List) return <Map<String, dynamic>>[];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}
