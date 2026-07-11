import '../core/validators.dart';
import '../data/models/cylinder_inspection.dart';

class ValidationResult {
  ValidationResult({
    required this.messages,
    required this.flaggedCount,
    required this.atRiskCount,
    required this.unsatisfactoryCount,
    required this.criticalCount,
    required this.photoCount,
    required this.repairCount,
  });

  final List<String> messages;
  final int flaggedCount;
  final int atRiskCount;
  final int unsatisfactoryCount;
  final int criticalCount;
  final int photoCount;
  final int repairCount;

  bool get canComplete => messages.isEmpty;
}

class InspectionValidationService {
  ValidationResult validateForCompletion(CylinderInspection inspection) {
    final messages = <String>[];
    void requireField(String label, String value) {
      if (isBlank(value)) messages.add('$label is required.');
    }

    requireField('Client / Customer', inspection.clientName);
    requireField('Project / Machine', inspection.projectMachine);
    requireField('Work Order Number', inspection.workOrderNumber);
    requireField('Asset / Equipment Name', inspection.assetEquipmentName);
    requireField('Location / Site', inspection.locationSite);
    requireField('Technician Name', inspection.technicianName);
    requireField('Servicing Shop', inspection.servicingShop);
    requireField('Cylinder Type', inspection.cylinderType);
    requireField('Cylinder Serial No.', inspection.cylinderSerialNumber);

    final equipment = inspection.equipmentDetails;
    requireField(
      'Cylinder type',
      equipment.cylinderType.isEmpty
          ? inspection.cylinderType
          : equipment.cylinderType,
    );
    requireField('Bore Size', equipment.boreSize);
    requireField('Rod Diameter', equipment.rodDiameter);
    requireField('Stroke Length', equipment.strokeLength);
    requireField('Working Pressure', equipment.workingPressure);
    requireField('OEM / Manufacturer', equipment.oemManufacturer);
    requireField('Machine Application', equipment.machineApplication);

    for (final finding in inspection.visualFindings) {
      if (finding.conditionRating == null) {
        messages.add('${finding.itemLabel} condition is required.');
      }
      if (finding.isFlagged && isBlank(finding.comment)) {
        messages.add('${finding.itemLabel} requires a comment.');
      }
      if (finding.isFlagged &&
          inspection.photosFor('visual_inspection', finding.itemKey).isEmpty) {
        messages.add('${finding.itemLabel} requires a photo.');
      }
    }

    for (final measurement in inspection.measurements) {
      if (!measurement.isSatisfied) {
        messages.add(
          '${measurement.itemLabel} must be measured or marked N/A.',
        );
      }
    }

    final failure = inspection.failureAnalysis;
    requireField('Observed Failure', failure.observedFailure);
    if (failure.selectedCauses.isEmpty && failure.customCauses.isEmpty) {
      messages.add('At least one possible cause is required.');
    }
    requireField('Probable Primary Cause', failure.probablePrimaryCause);
    requireField(
      'Technical Analysis Summary',
      failure.technicalAnalysisSummary,
    );

    for (final prompt in inspection.photoPrompts) {
      if (prompt.applicable &&
          inspection
              .photosFor('photographic_evidence', prompt.itemKey)
              .isEmpty) {
        messages.add(
          '${prompt.label} photo is required or must be marked N/A.',
        );
      }
    }

    if (inspection.criticalCount > 0 && !inspection.criticalAcknowledged) {
      messages.add('Critical / Out of Service acknowledgement is required.');
    }

    if (inspection.finalConclusion == null) {
      messages.add('Final condition decision is required.');
    }
    requireField('Conclusion explanation', inspection.conclusionExplanation);

    final tech = inspection.signatureFor(SignatureType.technician);
    if (tech == null ||
        isBlank(tech.printedName) ||
        isBlank(tech.signatureFilePath)) {
      messages.add('Technician signature is required.');
    }

    final client = inspection.signatureFor(SignatureType.client);
    if (client == null ||
        isBlank(client.printedName) ||
        isBlank(client.signatureFilePath)) {
      if (!inspection.clientSignatureSkipped ||
          isBlank(inspection.clientSignatureSkipReason)) {
        messages.add('Client signature or skipped reason is required.');
      }
    }

    return ValidationResult(
      messages: messages,
      flaggedCount: inspection.flaggedFindingCount,
      atRiskCount: inspection.atRiskCount,
      unsatisfactoryCount: inspection.unsatisfactoryCount,
      criticalCount: inspection.criticalCount,
      photoCount: inspection.photos.length,
      repairCount: inspection.repairCount,
    );
  }
}
