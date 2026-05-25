import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';

DateTime fixedNow() => DateTime(2026, 5, 23, 9);

Future<File> writeSamplePng(Directory directory, String name) async {
  await directory.create(recursive: true);
  final file = File('${directory.path}/$name.png');
  await file.writeAsBytes(samplePngBytes, flush: true);
  return file;
}

const samplePngBytes = <int>[
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  248,
  207,
  192,
  240,
  31,
  0,
  5,
  0,
  1,
  255,
  137,
  153,
  61,
  29,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];

Future<CylinderInspection> createCompleteInspection(
  InspectionRepository repository, {
  bool clientSigned = true,
  bool includeCritical = true,
}) async {
  final inspection = await repository.createInspection();
  applyCompleteFixture(inspection, includeCritical: includeCritical);

  final photo = await repository.photoService.addBytes(
    inspection: inspection,
    sectionKey: 'visual_inspection',
    itemKey: inspection.visualFindings.first.itemKey,
    bytes: samplePngBytes,
    caption: 'Rod seal leakage evidence',
  );
  inspection.photos.add(photo);

  for (final finding in inspection.visualFindings) {
    finding.conditionRating =
        finding.itemKey == 'barrel_internal_scoring' && includeCritical
        ? ConditionRating.critical
        : ConditionRating.satisfactory;
    finding.comment = finding.isFlagged
        ? 'Condition requires repair.'
        : 'Checked.';
    if (finding.isFlagged) {
      final flaggedPhoto = await repository.photoService.addBytes(
        inspection: inspection,
        sectionKey: 'visual_inspection',
        itemKey: finding.itemKey,
        bytes: samplePngBytes,
        caption: '${finding.itemLabel} evidence',
      );
      inspection.photos.add(flaggedPhoto);
    }
  }

  for (final measurement in inspection.measurements) {
    measurement.measuredValue = '100';
    measurement.toleranceSpec = '+/- 0.10';
    measurement.result = MeasurementResult.pass;
    measurement.notes = 'Within tolerance.';
  }

  for (final prompt in inspection.photoPrompts) {
    prompt.applicable = false;
  }

  inspection.signatures.add(
    await repository.signatureService.saveSignatureBytes(
      inspection: inspection,
      type: SignatureType.technician,
      printedName: 'CTS QA Technician',
      titlePosition: '',
      bytes: samplePngBytes,
    ),
  );

  if (clientSigned) {
    inspection.signatures.add(
      await repository.signatureService.saveSignatureBytes(
        inspection: inspection,
        type: SignatureType.client,
        printedName: 'QA Client Representative',
        titlePosition: 'Customer Representative',
        bytes: samplePngBytes,
      ),
    );
  } else {
    inspection.clientSignatureSkipped = true;
    inspection.clientSignatureSkipReason = 'Remote/internal inspection';
  }

  await repository.saveInspection(inspection);
  return inspection;
}

void applyCompleteFixture(
  CylinderInspection inspection, {
  bool includeCritical = true,
}) {
  inspection.clientName = 'Combined Technical Services QA';
  inspection.projectMachine = 'Cylinder QA Test Bench';
  inspection.workOrderNumber = 'CYL-QA-001';
  inspection.customerReference = 'QA-PO-001';
  inspection.assetEquipmentName = 'Hydraulic Cylinder Test Unit';
  inspection.locationSite = 'Live QA Test Location';
  inspection.technicianName = 'CTS QA Technician';
  inspection.servicingShop = 'CTS Test Shop';
  inspection.cylinderType = 'Double Acting Hydraulic Cylinder';
  inspection.cylinderSerialNumber = 'CYL-SN-QA-001';
  inspection.equipmentDetails.cylinderType = inspection.cylinderType;
  inspection.equipmentDetails.boreSize = '100';
  inspection.equipmentDetails.rodDiameter = '60';
  inspection.equipmentDetails.strokeLength = '500';
  inspection.equipmentDetails.workingPressure = '210';
  inspection.equipmentDetails.oemManufacturer = 'QA Manufacturer';
  inspection.equipmentDetails.machineApplication = 'Test bench application';
  inspection.equipmentDetails.cylinderSerialNumber =
      inspection.cylinderSerialNumber;
  inspection.equipmentDetails.clevisAndBearings =
      'Clevis and bearing condition checked';
  inspection.failureAnalysis.observedFailure =
      'Cylinder shows leakage at rod seal area with visible rod surface damage.';
  inspection.failureAnalysis.selectedCauses
    ..clear()
    ..addAll([
      'Contaminated hydraulic oil',
      'Misalignment',
      'Seal deterioration',
      'Shock loading',
    ]);
  inspection.failureAnalysis.customCauses
    ..clear()
    ..add('Contamination-related wear');
  inspection.failureAnalysis.probablePrimaryCause =
      'Seal deterioration with contamination-related wear';
  inspection.failureAnalysis.technicalAnalysisSummary =
      'Inspection findings indicate seal wear, rod surface damage, and internal scoring. Corrective repair is required before return to service.';
  for (final repair in inspection.recommendedRepairs) {
    repair.selected = {
      'Replace seal kit',
      'Re-chrome rod',
      'Replace piston wear rings',
      'Hone cylinder barrel',
      'Flush hydraulic system',
      'Replace hydraulic filters',
    }.contains(repair.repairType);
    if (repair.selected) {
      repair.notes = 'Include in repair quote.';
    }
  }
  inspection.recommendedRepairs.add(
    RecommendedRepair(
      id: 'custom-repair',
      inspectionId: inspection.id,
      repairType: 'Custom',
      customRepairText:
          'Inspect and replace damaged clevis bearing if excessive play is confirmed.',
      notes: 'Verify during teardown.',
      selected: true,
      createdAt: fixedNow(),
    ),
  );
  inspection.customPreventativeRecommendations
    ..clear()
    ..add('Review cylinder alignment after installation.');
  inspection.finalConclusion = ConclusionDecision.repairable;
  inspection.conclusionExplanation =
      'Cylinder is repairable subject to rod surface restoration, seal kit replacement, barrel honing, and component inspection.';
  inspection.criticalAcknowledged = includeCritical;
}
