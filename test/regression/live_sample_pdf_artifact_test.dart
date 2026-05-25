import 'dart:io';

import 'package:cts_hydraulic_cylinder_inspection_app/data/models/cylinder_inspection.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/data/repositories/inspection_repository.dart';
import 'package:cts_hydraulic_cylinder_inspection_app/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/inspection_test_utils.dart';

void main() {
  test('generates live QA sample PDF artifact', () async {
    final root = Directory('build/live_acceptance_data');
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
    final repository = InspectionRepository(
      rootDirectory: root,
      clock: fixedNow,
    );
    await repository.initialize();
    final inspection = await repository.createInspection();

    inspection.clientName = 'Combined Technical Services QA';
    inspection.projectMachine = 'Cylinder QA Test Bench';
    inspection.workOrderNumber = 'CYL-QA-001';
    inspection.customerReference = 'QA-PO-001';
    inspection.assetEquipmentName = 'Hydraulic Cylinder Test Unit';
    inspection.locationSite = 'Live QA Test Location';
    inspection.technicianName = 'Codex QA Technician';
    inspection.servicingShop = 'CTS Test Shop';
    inspection.cylinderType = 'Double Acting Hydraulic Cylinder';
    inspection.cylinderSerialNumber = 'CYL-SN-QA-001';
    inspection.equipmentDetails
      ..cylinderType = inspection.cylinderType
      ..boreSize = '100'
      ..rodDiameter = '60'
      ..strokeLength = '500'
      ..workingPressure = '210'
      ..oemManufacturer = 'QA Manufacturer'
      ..machineApplication = 'Test bench application'
      ..cylinderSerialNumber = inspection.cylinderSerialNumber
      ..clevisAndBearings = 'Clevis and bearing condition checked';

    final ratings = <String, ConditionRating>{
      'hydraulic_oil_leakage': ConditionRating.monitor,
      'cylinder_barrel': ConditionRating.satisfactory,
      'chrome_rod_surface': ConditionRating.unsatisfactory,
      'mounting_points': ConditionRating.satisfactory,
      'corrosion_or_contamination': ConditionRating.monitor,
      'piston_seal_condition': ConditionRating.unsatisfactory,
      'rod_seal_condition': ConditionRating.unsatisfactory,
      'wear_ring_condition': ConditionRating.monitor,
      'barrel_internal_scoring': ConditionRating.critical,
      'piston_condition': ConditionRating.monitor,
      'rod_straightness_condition': ConditionRating.monitor,
    };
    for (final finding in inspection.visualFindings) {
      finding.conditionRating = ratings[finding.itemKey];
      finding.comment = finding.isFlagged
          ? '${finding.itemLabel} requires corrective action.'
          : '${finding.itemLabel} checked.';
      if (finding.isFlagged) {
        inspection.photos.add(
          await repository.photoService.addBytes(
            inspection: inspection,
            sectionKey: 'visual_inspection',
            itemKey: finding.itemKey,
            bytes: samplePngBytes,
            caption: '${finding.itemLabel} evidence',
          ),
        );
      }
    }
    inspection.criticalAcknowledged = true;

    for (final measurement in inspection.measurements) {
      measurement
        ..measuredValue = '100'
        ..toleranceSpec = '+/- 0.10'
        ..result = MeasurementResult.pass
        ..notes = 'Measured during live QA sample.';
    }

    inspection.failureAnalysis.observedFailure =
        'Cylinder shows leakage at rod seal area with visible rod surface damage and suspected internal barrel scoring.';
    inspection.failureAnalysis.selectedCauses
      ..clear()
      ..addAll([
        'Contaminated hydraulic oil',
        'Misalignment',
        'Seal deterioration',
        'Shock loading',
      ]);
    inspection.failureAnalysis.customCauses.clear();
    inspection.failureAnalysis.probablePrimaryCause =
        'Seal deterioration with contamination-related wear';
    inspection.failureAnalysis.technicalAnalysisSummary =
        'Inspection findings indicate seal wear, rod surface damage, and internal scoring. Corrective repair is required before return to service.';

    for (final prompt in inspection.photoPrompts) {
      inspection.photos.add(
        await repository.photoService.addBytes(
          inspection: inspection,
          sectionKey: 'photographic_evidence',
          itemKey: prompt.itemKey,
          bytes: samplePngBytes,
          caption: prompt.label,
        ),
      );
    }

    for (final repair in inspection.recommendedRepairs) {
      repair.selected = {
        'Replace seal kit',
        'Re-chrome rod',
        'Replace piston wear rings',
        'Hone cylinder barrel',
        'Flush hydraulic system',
        'Replace hydraulic filters',
      }.contains(repair.repairType);
      if (repair.selected) repair.notes = 'Include in repair scope.';
    }
    inspection.recommendedRepairs.add(
      RecommendedRepair(
        inspectionId: inspection.id,
        repairType: 'Custom',
        customRepairText:
            'Inspect and replace damaged clevis bearing if excessive play is confirmed.',
        notes: 'Confirm during teardown.',
        selected: true,
        createdAt: fixedNow(),
      ),
    );

    inspection.finalConclusion = ConclusionDecision.repairable;
    inspection.conclusionExplanation =
        'Cylinder is repairable subject to rod surface restoration, seal kit replacement, barrel honing, and component inspection.';
    inspection.signatures.add(
      await repository.signatureService.saveSignatureBytes(
        inspection: inspection,
        type: SignatureType.technician,
        printedName: 'Codex QA Technician',
        titlePosition: '',
        bytes: samplePngBytes,
      ),
    );
    inspection.signatures.add(
      await repository.signatureService.saveSignatureBytes(
        inspection: inspection,
        type: SignatureType.client,
        printedName: 'QA Client Representative',
        titlePosition: 'Customer Representative',
        bytes: samplePngBytes,
      ),
    );

    await repository.saveInspection(inspection);
    final completed = await repository.markComplete(inspection.id);
    final report = await PdfService(rootDirectory: root).generate(completed);
    await repository.recordGeneratedPdfPath(completed.id, report.path);

    expect(File(report.path).existsSync(), isTrue);
    expect(File(report.path).lengthSync(), greaterThan(1000));
    expect(report.textSnapshot, contains('CYL-QA-001'));
    expect(report.textSnapshot, contains('CYL-SN-QA-001'));
  });
}
